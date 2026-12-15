//! XmlPort layouts that run only as their corpus file measures them. Each predicate requires, by equality, the facts every
//! port of that file has; the result is stored on the IR node (or, for a probe not pinned yet, as the port's assumption) and
//! read by al-vm. Every other layout keeps main's result.

use super::{Context, INERT_OBJECT_PROPERTIES, Layout, bool_prop, split_source_at_dot, table_object};
use crate::members::FieldClass;
use crate::types::Ty;
use al_ir as ir;
use ir::XmlNodeKind as K;

/// The port's own properties are `required` (lower-case name and value), each once, the names of `free` each once with any
/// value, and besides them only `Format = Xml`, `UseRequestPage = false` (as every probe port declares them) and the
/// properties that change nothing (`INERT_OBJECT_PROPERTIES`).
fn port_properties(layout: &Layout, required: &[(&str, &str)], free: &[&str]) -> bool {
    let props = &layout.object_properties;
    let once = |name: &str, value: &str| {
        props
            .iter()
            .filter(|(n, v)| n == name && v.eq_ignore_ascii_case(value))
            .count()
            == 1
    };
    required.iter().all(|(n, v)| once(n, v))
        && free.iter().all(|f| props.iter().filter(|(n, _)| n == f).count() == 1)
        && props.iter().all(|(n, v)| {
            required.iter().any(|(r, _)| r == n)
                || free.contains(&n.as_str())
                || (n == "format" && v.eq_ignore_ascii_case("xml"))
                || (n == "userequestpage" && bool_prop(v) == Some(false))
                || INERT_OBJECT_PROPERTIES.contains(&n.as_str())
        })
}

/// The properties of node `i` are exactly `want` (name and value, compared ignoring case), in any order. An `XmlName` that
/// names the node's own name exactly is left out: the IR node is then the same as without it (`xml_name`).
fn node_properties(layout: &Layout, i: usize, want: &[(&str, &str)]) -> bool {
    let node = &layout.nodes[i];
    let props: Vec<(String, String)> = node
        .section
        .properties()
        .map(|p| (p.name(), p.value_text().trim().to_string()))
        .filter(|(n, v)| !(n.eq_ignore_ascii_case("XmlName") && crate::scan::unquote_xmlport(v) == node.name))
        .collect();
    props.len() == want.len()
        && want.iter().all(|(n, v)| {
            props
                .iter()
                .any(|(pn, pv)| pn.eq_ignore_ascii_case(n) && pv.eq_ignore_ascii_case(v))
        })
}

/// The lower-case names of the triggers of node `i`.
fn triggers(layout: &Layout, i: usize) -> Vec<String> {
    layout.nodes[i]
        .section
        .triggers()
        .map(|t| t.name().to_ascii_lowercase())
        .collect()
}

fn kids(layout: &Layout, i: usize) -> Vec<usize> {
    (0..layout.nodes.len())
        .filter(|&k| layout.nodes[k].parent == Some(i))
        .collect()
}

/// Node `t` is a table element right below the root text element.
fn table_below_root(layout: &Layout, t: usize) -> bool {
    layout.nodes[t].kind == K::Table
        && layout.nodes[t]
            .parent
            .is_some_and(|r| layout.nodes[r].parent.is_none() && layout.nodes[r].kind == K::Text)
}

/// The field node `f` names the table element `t` as its source.
fn of_table(layout: &Layout, f: usize, t: usize) -> bool {
    layout.nodes[f]
        .args
        .get(1)
        .and_then(|s| split_source_at_dot(s))
        .is_some_and(|(table, _)| crate::scan::unquote_xmlport(table).eq_ignore_ascii_case(&layout.nodes[t].name))
}

/// The facts of the import layout of xmlports/import/XpAfterAssignTableRelation.al (ports 77702-77740,
/// :138-1324) that field node `i` shares with every port there, each by equality:
/// - the port declares `Direction = Import`, `Encoding = UTF8`, `FormatEvaluate = Xml` (:141-145);
/// - its table element is right below the root text element and declares nothing or only `UseTemporary = true` (:151-153,
///   :345); its triggers are OnBeforeInsertRecord, OnAfterInsertRecord or neither (:169-177);
/// - every node of the table element is a field attribute or field element of it without nodes below it (:154-155).
///
/// The result is the number of those nodes that have a trigger.
fn import_layout_triggered(layout: &Layout, i: usize) -> Option<usize> {
    let t = layout.nodes[i].parent?;
    let siblings = kids(layout, t);
    let field_leaves = siblings.iter().all(|&k| {
        matches!(layout.nodes[k].kind, K::Field | K::FieldAttr) && of_table(layout, k, t) && !layout.has_children(k)
    });
    let table_triggers = triggers(layout, t)
        .iter()
        .all(|name| name == "onbeforeinsertrecord" || name == "onafterinsertrecord");
    let shared = port_properties(
        layout,
        &[("direction", "import"), ("encoding", "utf8"), ("formatevaluate", "xml")],
        &[],
    ) && layout.format == ir::XmlFormat::Xml
        && table_below_root(layout, t)
        && (node_properties(layout, t, &[]) || node_properties(layout, t, &[("UseTemporary", "true")]))
        && table_triggers
        && field_leaves;
    shared.then(|| siblings.iter().filter(|&&k| !triggers(layout, k).is_empty()).count())
}

/// Field node `i` in the import layout with OnAfterAssignField (corpus:"XP AAR Tests" ports 77702-77706, 77709-77711,
/// 77713, 77715, 77730-77731, 77734-77735, 77737-77738 and 77740): the facts of `import_layout_triggered`, and exactly one node of the table
/// element has a trigger: node `i`, with OnAfterAssignField only, declaring nothing (corpus:xmlport:"XP AAR Attr"), only `FieldValidate = No` (corpus:xmlport:"XP AAR Attr NoVal",
/// corpus:xmlport:"XP AAR Elem NoVal") or only `FieldValidate = Yes` (corpus:xmlport:"XP AAR Attr FVYes").
///
/// What al-vm `xmlports/after_assign.rs` checks on top: the field, its relation and validate code, and the record.
pub(super) fn after_assign_layout(layout: &Layout, i: usize) -> bool {
    import_layout_triggered(layout, i) == Some(1)
        && triggers(layout, i) == ["onafterassignfield"]
        && (node_properties(layout, i, &[])
            || node_properties(layout, i, &[("FieldValidate", "No")])
            || node_properties(layout, i, &[("FieldValidate", "Yes")]))
}

/// Field node `i` in the import layout without triggers of the four temporary ports that change main's result
/// (XpAfterAssignTableRelation.al ports 77714 :576, 77717 :694, 77719 :765 and 77732 :935). Each fact by equality, as all
/// four have it:
/// - the facts of `import_layout_triggered`, and no node of the table element has a trigger;
/// - the port declares no trigger;
/// - the root text element declares nothing, has no trigger and holds only the table element;
/// - the table element holds two nodes: first a field attribute that declares nothing, then `i` (:592-593, :710-711,
///   :781-782, :951-952);
/// - node `i` declares nothing (:711, :782) or only `FieldValidate = Yes` (:954).
///
/// What al-vm `xmlports/after_assign.rs` checks on top: the field of the first node (the table's Integer key field), the
/// field of `i`, its relation and validate code, and the record; only a temporary table element changes main's result there.
pub(super) fn plain_import_layout(layout: &Layout, i: usize) -> bool {
    let Some(t) = layout.nodes[i].parent else {
        return false;
    };
    let Some(root) = layout.nodes[t].parent else {
        return false;
    };
    import_layout_triggered(layout, i) == Some(0)
        && layout.object_triggers.is_empty()
        && node_properties(layout, root, &[])
        && triggers(layout, root).is_empty()
        && kids(layout, root) == [t]
        && matches!(kids(layout, t)[..], [first, second] if second == i
            && layout.nodes[first].kind == K::FieldAttr
            && node_properties(layout, first, &[]))
        && (node_properties(layout, i, &[]) || node_properties(layout, i, &[("FieldValidate", "Yes")]))
}

/// Text element `i` in the export shape of xmlports/shapes-properties/XpTextElemFieldAttrExport.al (ports
/// 77721-77727, :43-361). Each fact by equality, as every port there with a field attribute has it:
/// - the port declares `Direction = Export` and `FormatEvaluate = Xml` (:46-49), no Encoding and no namespace;
/// - its table element is right below the root text element and declares exactly `MinOccurs = Zero`, `UseTemporary = true`
///   (:57-60);
/// - `i` declares `MaxOccurs = Once`, with or without `MinOccurs = Zero` (:64-65, :204), and has no trigger (:109) or only
///   OnBeforePassVariable (:68); it is the only text element of the table element with a field attribute;
/// - its one node is a field attribute of a Normal Boolean field (:33), or with the trigger a Text field (:34, :300), of that
///   table element, without properties or triggers (:66).
pub(super) fn text_attr_export(cx: &Context, layout: &Layout, i: usize) -> bool {
    let n = &layout.nodes[i];
    let Some(t) = n.parent else {
        return false;
    };
    let [attr] = kids(layout, i)[..] else {
        return false;
    };
    let with_attr = |k: usize| {
        layout.nodes[k].kind == K::Text && kids(layout, k).iter().any(|&a| layout.nodes[a].kind == K::FieldAttr)
    };
    let one_such = kids(layout, t).into_iter().filter(|&k| with_attr(k)).count() == 1;
    let element_triggers = triggers(layout, i);
    port_properties(layout, &[("direction", "export"), ("formatevaluate", "xml")], &[])
        && layout.format == ir::XmlFormat::Xml
        && n.kind == K::Text
        && table_below_root(layout, t)
        && node_properties(layout, t, &[("MinOccurs", "Zero"), ("UseTemporary", "true")])
        && (node_properties(layout, i, &[("MaxOccurs", "Once")])
            || node_properties(layout, i, &[("MaxOccurs", "Once"), ("MinOccurs", "Zero")]))
        && (element_triggers.is_empty() || element_triggers == ["onbeforepassvariable"])
        && one_such
        && layout.nodes[attr].kind == K::FieldAttr
        && of_table(layout, attr, t)
        && node_properties(layout, attr, &[])
        && triggers(layout, attr).is_empty()
        && measured_attr_field(cx, layout, attr, t, !element_triggers.is_empty())
}

/// The field of attribute `attr` is a Normal field of the table of table element `t`: Boolean (:33, with and without the
/// element's trigger, :66 and :113) or, with the trigger, Text (:34, :300).
fn measured_attr_field(cx: &Context, layout: &Layout, attr: usize, t: usize, with_trigger: bool) -> bool {
    let Some(table) = layout.nodes[t].args.get(1).and_then(|name| table_object(cx, name)) else {
        return false;
    };
    let Some((_, field)) = layout.nodes[attr].args.get(1).and_then(|s| split_source_at_dot(s)) else {
        return false;
    };
    let field = crate::scan::unquote_xmlport(field);
    cx.members[table]
        .fields
        .iter()
        .find(|f| f.name.eq_ignore_ascii_case(&field))
        .is_some_and(|f| {
            f.class == FieldClass::Normal && (f.ty == Ty::Boolean || (with_trigger && matches!(f.ty, Ty::Text(_))))
        })
}

/// What the model of a port whose Namespaces no element uses (`unused_prefixes`) tells besides "serve it".
#[derive(Clone, Debug, PartialEq)]
pub struct UnusedPrefixes {
    /// The prefix every element below the root is written with: the one whose uri equals the DefaultNamespace (corpus PR 2280
    /// XpNestedNsPrefixTests.al XNS_N6_Export, XNS_N9_Export). The root and the attributes are written without it.
    pub element_prefix: Option<String>,
}

/// The default namespace properties of a port that declares Namespaces.
#[derive(Clone, Copy, PartialEq)]
enum NsDefault {
    /// DefaultNamespace and UseDefaultNamespace = true (XpUnusedNsPrefix.al :34-35, XpNestedNsPorts.al port 74700).
    DnUdn,
    /// Neither property (XpUnusedNsPrefix.al :134-140, XpNestedNsPorts.al port 74754).
    Neither,
    /// DefaultNamespace and UseDefaultNamespace = false (XpUnusedNsPrefix.al :164-165, XpNestedNsPorts.al port 74755).
    DnNoUdn,
    /// UseDefaultNamespace = true alone (XpUnusedNsPrefix.al :190, XpNestedNsPorts.al port 74756).
    UdnNoDn,
    /// DefaultNamespace alone (XpNestedNsPorts.al port 74760).
    DnAlone,
}

/// The measured `Encoding`s of such a port.
const ENCODINGS: [&str; 2] = ["utf8", "utf16"];

/// The measured `Direction`s with the default namespace properties they were measured with: an export with every one of them;
/// an import in both directions or in the import direction only with the documents of XpNestedNsImportTests.al (B1-B6) and
/// XpUnusedNsPrefix.al XUP_Both_ExportImport.
const DIRECTIONS: &[(&str, &[NsDefault])] = &[
    (
        "export",
        &[
            NsDefault::DnUdn,
            NsDefault::Neither,
            NsDefault::DnNoUdn,
            NsDefault::UdnNoDn,
            NsDefault::DnAlone,
        ],
    ),
    ("both", &[NsDefault::DnUdn, NsDefault::Neither]),
    ("import", &[NsDefault::DnUdn]),
];

/// The port's default namespace properties, when it is a measured cell of `DIRECTIONS` and `ENCODINGS`. Besides those the port
/// declares only what `port_properties` lets through.
fn ns_default(layout: &Layout) -> Option<(NsDefault, &'static str)> {
    DIRECTIONS.iter().find_map(|(direction, defaults)| {
        defaults.iter().find_map(|&default| {
            ENCODINGS
                .iter()
                .any(|encoding| ns_port_properties(layout, default, encoding, direction))
                .then_some((default, *direction))
        })
    })
}

fn ns_port_properties(layout: &Layout, default: NsDefault, encoding: &str, direction: &str) -> bool {
    let mut required = vec![("direction", direction), ("encoding", encoding)];
    let (udn, dn) = match default {
        NsDefault::DnUdn => (Some("true"), true),
        NsDefault::Neither => (None, false),
        NsDefault::DnNoUdn => (Some("false"), true),
        NsDefault::UdnNoDn => (Some("true"), false),
        NsDefault::DnAlone => (None, true),
    };
    if let Some(value) = udn {
        required.push(("usedefaultnamespace", value));
    }
    let free: &[&str] = if dn {
        &["namespaces", "defaultnamespace"]
    } else {
        &["namespaces"]
    };
    port_properties(layout, &required, free)
}

/// The model of an Xml port whose Namespaces no element uses (corpus PR 2280 XpNestedNs*.al, assumption
/// `xmlport-unused-namespace-prefix`; the layouts of XpUnusedNsPrefix.al, corpus PR 1663, are cells of it). BC writes the
/// root with the prefixes in the order of the property, then the root's own attributes, then the default xmlns; every element
/// is in the port's namespace, and depth, number of leaves and kind of the elements below change nothing. The gate reads, each
/// by equality with the cells that measured it:
/// - the port: `Format = Xml`, `Direction`, `Encoding` and the default namespace properties (`ns_default`), no request page,
///   no trigger or OnPreXmlPort and OnPostXmlPort with empty bodies (XNS_X4_Export);
/// - the prefixes (`prefixes_measured`): one or more named prefixes with non-empty uris;
/// - every node of the schema (`node_measured`).
///
/// `default_namespace` is the port's DefaultNamespace as declared, `id` its object id.
pub(super) fn unused_prefixes(
    layout: &Layout,
    default_namespace: Option<&str>,
    id: Option<u32>,
) -> Option<UnusedPrefixes> {
    let (default, direction) = ns_default(layout)?;
    let export = direction == "export";
    let element_prefix = prefixes_measured(layout, default, default_namespace, id?)?;
    let object_triggers_ok = layout.object_triggers.is_empty()
        || (layout.empty_object_triggers == layout.object_triggers
            && layout.object_triggers.len() == 2
            && ["onprexmlport", "onpostxmlport"]
                .iter()
                .all(|t| layout.object_triggers.iter().any(|o| o == t)));
    let nodes_ok = layout
        .nodes
        .first()
        .is_some_and(|r| r.parent.is_none() && r.kind == K::Text)
        && node_properties(layout, 0, &[])
        && triggers(layout, 0).is_empty()
        && !kids(layout, 0).is_empty()
        && (1..layout.nodes.len()).all(|i| node_measured(layout, i, export));
    let text_only = layout.nodes.iter().all(|n| n.kind == K::Text);
    (layout.format == ir::XmlFormat::Xml
        && !layout.request_page
        && object_triggers_ok
        && nodes_ok
        // An element written with a prefix is measured for text elements of an export only (N6, N9); the table element of
        // an import for Direction = Both only (XUP_Both_ExportImport).
        && (element_prefix.is_none() || (export && text_only))
        && (direction != "import" || text_only))
        .then_some(UnusedPrefixes { element_prefix })
}

/// The Namespaces of the port. Each prefix is named (an empty uri and the empty prefix are not measured), not `xml` or `xmlns`
/// and declared once, with a non-empty uri. The uris of the cells of XpUnusedNsPrefix.al differ from each other, from the
/// DefaultNamespace and from BC's own namespace of the port `urn:microsoft-dynamics-nav/xmlports/x<id>`; with
/// DefaultNamespace and UseDefaultNamespace = true (XpNestedNsPorts.al ports 74747-74753) a uri may also equal BC's own
/// namespace (at most one prefix: XNS_N8_Export, XNS_N11_Export), equal the DefaultNamespace (at most one prefix: the elements
/// below the root are then written with that prefix, XNS_N6_Export, XNS_N9_Export) or equal the uri of one other prefix
/// (XNS_N7_Export). Every other relation keeps main's refusal. The result is the prefix of the elements, if any.
fn prefixes_measured(
    layout: &Layout,
    default: NsDefault,
    default_namespace: Option<&str>,
    id: u32,
) -> Option<Option<String>> {
    let own = super::namespaces::bc_own_namespace(id);
    let ns = &layout.namespaces;
    let distinct_names = ns
        .iter()
        .enumerate()
        .all(|(i, (p, _))| !ns[..i].iter().any(|(q, _)| q == p));
    let named = !ns.is_empty()
        && distinct_names
        && ns
            .iter()
            .all(|(p, u)| !p.is_empty() && p != "xml" && p != "xmlns" && !u.is_empty())
        && default_namespace.is_none_or(|d| !d.is_empty());
    let equal_to = |uri: &str| ns.iter().filter(|(_, u)| u == uri).count();
    let sharing = |u: &str| ns.iter().filter(|(_, v)| v == u).count();
    let related = |u: &str| Some(u) == default_namespace || *u == own || sharing(u) > 1;
    let plain = ns.iter().all(|(_, u)| !related(u));
    let nested = default == NsDefault::DnUdn
        && ns.iter().all(|(_, u)| sharing(u) <= 2)
        && default_namespace.is_some_and(|d| equal_to(d) <= 1)
        && equal_to(&own) <= 1;
    if !named || !(plain || nested) {
        return None;
    }
    Some(
        default_namespace
            .filter(|_| default == NsDefault::DnUdn)
            .and_then(|d| ns.iter().find(|(_, u)| u == d))
            .map(|(p, _)| p.clone()),
    )
}

/// The facts of a plain XML name (an element name that needs no escaping): letters, digits and underscore, not starting with
/// a digit (the values of XmlName in XpNestedNsPorts.al: State, Sev, Item).
fn plain_xml_name(value: &str) -> bool {
    let name = crate::scan::unquote_xmlport(value);
    name.chars().next().is_some_and(|c| c.is_ascii_alphabetic() || c == '_')
        && name.chars().all(|c| c.is_ascii_alphanumeric() || c == '_')
}

/// The lower-case names of the properties of node `i`.
fn property_names(layout: &Layout, i: usize) -> Vec<String> {
    layout.nodes[i]
        .section
        .properties()
        .map(|p| p.name().to_ascii_lowercase())
        .collect()
}

/// Node `i` (not the root) is a node the cells measured, below a parent that is (every node of the schema is checked). An
/// export has the nodes of XpNestedNs*.al (the layouts of XpUnusedNsPrefix.al are among them); an import, in a port of
/// Direction Both or Import, the text elements of the documents of XpNestedNsImportTests.al and the table element of
/// XpUnusedNsPrefix.al XUP_Both_ExportImport.
/// - A text element declares nothing, or (export) only an XmlName of a plain name or only `MinOccurs = Zero` (XNS_X1_Export,
///   XNS_X2_Export). It has no trigger or only OnBeforePassVariable (XNS_G0_Export, XNS_G2_Export); in an import a leaf has
///   OnBeforePassVariable and OnAfterAssignVariable (XNS_B1_Import) and an element with nodes below it no trigger. It is below
///   a text element or (export) a table element.
/// - A text attribute (export) declares nothing, or only a NamespacePrefix that names the second of two declared prefixes
///   (XNS_A4_Export, XUP_TextAttr_Export); it has OnBeforePassVariable, nothing below it and a text element above it that is
///   not in a table element.
/// - A table element is right below a text element that is not in a table element (in an import: right below the root),
///   declares nothing, or only an XmlName of a plain name, has no trigger and holds a field attribute (none or one, first),
///   then one or two field elements and (export) text elements (XNS_T1_Export - XNS_T11_Export); in an import exactly one field
///   attribute and one field element.
/// - A field attribute or field element declares nothing, has no trigger, nothing below it and is a field of its table element.
fn node_measured(layout: &Layout, i: usize, export: bool) -> bool {
    let n = &layout.nodes[i];
    let Some(parent) = n.parent else {
        return false;
    };
    let kind_of = |k: usize| layout.nodes[k].kind;
    let in_table = |mut k: usize| {
        while let Some(p) = layout.nodes[k].parent {
            if kind_of(p) == K::Table {
                return true;
            }
            k = p;
        }
        false
    };
    let names = property_names(layout, i);
    let trig = triggers(layout, i);
    let xml_name = names == ["xmlname"] && layout.property(i, "XmlName").is_some_and(|v| plain_xml_name(&v));
    match n.kind {
        K::Text => {
            let props = names.is_empty()
                || (export
                    && (xml_name || (names == ["minoccurs"] && node_properties(layout, i, &[("MinOccurs", "Zero")]))));
            let triggers_ok = match (export, layout.has_children(i)) {
                (true, _) => trig.is_empty() || trig == ["onbeforepassvariable"],
                (false, true) => trig.is_empty(),
                (false, false) => {
                    trig.len() == 2
                        && trig.contains(&"onbeforepassvariable".to_string())
                        && trig.contains(&"onafterassignvariable".to_string())
                }
            };
            props && triggers_ok && (kind_of(parent) == K::Text || (export && kind_of(parent) == K::Table))
        }
        K::TextAttr => {
            let second = layout
                .property(i, "NamespacePrefix")
                .map(|p| crate::scan::unquote_xmlport(&p))
                .is_some_and(|p| matches!(&layout.namespaces[..], [_, (second, _)] if *second == p));
            export
                && (names.is_empty() || (names == ["namespaceprefix"] && second))
                && trig == ["onbeforepassvariable"]
                && !layout.has_children(i)
                && kind_of(parent) == K::Text
                && !in_table(i)
        }
        K::Table => {
            let ks = kids(layout, i);
            let attrs = ks.iter().take_while(|&&k| kind_of(k) == K::FieldAttr).count();
            let rest = &ks[attrs..];
            let fields = rest.iter().filter(|&&k| kind_of(k) == K::Field).count();
            let others = rest
                .iter()
                .all(|&k| kind_of(k) == K::Field || (export && kind_of(k) == K::Text));
            let counts = if export {
                attrs <= 1 && (fields == 1 || fields == 2)
            } else {
                attrs == 1 && rest.len() == 1 && fields == 1 && layout.nodes[parent].parent.is_none()
            };
            (names.is_empty() || xml_name)
                && trig.is_empty()
                && kind_of(parent) == K::Text
                && !in_table(i)
                && others
                && counts
        }
        K::Field | K::FieldAttr => {
            names.is_empty()
                && trig.is_empty()
                && !layout.has_children(i)
                && kind_of(parent) == K::Table
                && of_table(layout, i, parent)
        }
    }
}

/// The port's assumption when it is such a port (`ir::XmlPort::assumes`; al-vm reads it to know the port's import).
pub(super) fn unused_prefixes_assumes(layout: &Layout) -> Vec<al_builtins::assumptions::Assumption> {
    layout
        .unused_prefixes
        .as_ref()
        .map(|_| al_builtins::assumptions::Assumption::XmlportUnusedNamespacePrefix)
        .into_iter()
        .collect()
}
