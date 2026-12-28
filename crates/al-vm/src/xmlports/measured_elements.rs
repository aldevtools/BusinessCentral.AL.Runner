//! The table elements of an Xml export for which two rules were measured: a Break in OnPreXmlItem that ends the content of the
//! parent ([`break_ends_parent`]) and an `order(..)` without a sorting that gives the primary key ([`order_gives_key`]).
//!
//! Each rule lists what it admits: where the element stands, its link, occurrences, table, view and triggers, its parent, and the
//! siblings after it. A property with any other value keeps the answer the runner gave before the rule (issue 12245). To widen a
//! rule, measure a cell and add its values here. The names `B_*` and `V_*` are cells measured on a local Business Central, version
//! 28.5 (the table in pull request 11262); the other names are tests of corpus-pr2583:"REC FG1 R10 Element Row Tests".
//!
//! The number of the pass and of the levels above are counts, not shapes, and are not read. Both callers run for `Format = Xml`
//! without InlineSchema only (`xp_apply_source_view` refuses the others, `xp_export_inline` writes no sibling).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

const PRE: &str = "onprexmlitem";
const ROW: &str = "onaftergetrecord";

/// Where a table element stands.
#[derive(Clone, Copy)]
enum Place {
    /// Right below the root text element.
    Root,
    /// Right below a table element.
    Table,
}

/// How a table element names its parent.
#[derive(Clone, Copy)]
enum Link {
    None,
    /// LinkTable without LinkFields.
    Table,
    /// LinkTable with LinkFields.
    Fields,
}

/// MinOccurs and MaxOccurs as declared.
#[derive(Clone, Copy, PartialEq)]
enum Occurs {
    Neither,
    Zero,
    OnceOnce,
    OnceUnbounded,
}

/// Whether a Break in OnPreXmlItem of table element `node` also ends the content of its parent. None of the siblings after it runs
/// a trigger or is written; the next row of the parent passes them again. Below the root text element the document ends there, and
/// OnPostXmlPort still runs.
pub(super) fn break_ends_parent(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    let element = match (place(schema, node), link(n), occurs(n)) {
        // B_TTFD_P and its siblings
        (Some(Place::Root), Some(Link::None), Some(Occurs::Neither)) => true,
        // B_ZeroNT_C, B_OnceT_C, B_TTFD_C, Break_SetKey
        (Some(Place::Table), Some(Link::None), Some(Occurs::Zero | Occurs::OnceOnce | Occurs::OnceUnbounded)) => true,
        // B_LinkTTFD_C
        (Some(Place::Table), Some(Link::Fields), Some(Occurs::OnceUnbounded)) => true,
        _ => false,
    };
    let after = siblings_after(schema, node);
    let measured = element
        && plain_table(schema, n)
        && triggers_are(n, &[PRE, ROW])
        && after.iter().all(|&s| passed_over(schema, s));
    if measured && !after.is_empty() {
        assume(Assumption::GroupOneFilterFormsOtherVariable);
    }
    measured
}

/// The key and direction of a record: `key`, `adhoc`, `ascending`, `field_descending`.
pub(super) type KeyOrder = (usize, Option<(usize, Vec<usize>)>, bool, u32);

pub(super) fn key_order(r: &al_builtins::value::RecordState) -> KeyOrder {
    (r.key, r.adhoc.clone(), r.ascending, r.field_descending)
}

/// The text of the mark `XP_ORDER_KEY`: table element `node`, and the filters, key and direction the export left on its record `r`.
pub(super) fn order_key_mark(node: usize, r: &al_builtins::value::RecordState) -> String {
    let state = UnlinkedPass::of(r);
    format!("{node} {} {}", state.filters, state.first_key)
}

/// `None` when the export's [`order_gives_key`] did not say yes for table element `node` of `inst`, else whether its record `r`
/// is still as the export left it, in the company of the cells. A later reader asks this and decides nothing again. No cell has
/// a parent's trigger that sets a key or a filter on the record before the first pass, so that gives `false`.
pub(super) fn order_gave_key(inst: &Inst, node: usize, r: &al_builtins::value::RecordState) -> Option<bool> {
    let prefix = format!("{node} ");
    let inst = inst.borrow();
    let (_, mark) = inst
        .xp_text
        .iter()
        .find(|(k, v)| *k == XP_ORDER_KEY && v.starts_with(&prefix))?;
    Some(r.company.is_none() && *mark == order_key_mark(node, r))
}

/// Whether the SourceTableView of table element `node`, just applied to its record `r`, has an ORDER without a sorting that gives
/// the record its key: the primary key in that direction, at every pass. `left` is the key and direction the record had before
/// the view, `unfiltered` whether it held no filter then, in any filter group (`SetTableView` copies the caller's filters with
/// their groups, the view's number among them). Asked once per export, where the view is applied ([`order_gave_key`]).
///
/// The V cells ran with no SetTableView and with one that left the primary key or a declared key, in either direction, so those
/// are replaced. Linked_DescV_None calls no SetTableView: its element keeps main's answer unless `left` is the record's own
/// order, the primary key ascending. No cell has a SetCurrentKey on fields of no key, a SetAscending on a field, a filter before
/// the view, MarkedOnly or another company.
pub(super) fn order_gives_key(
    schema: &Schema,
    node: usize,
    r: &al_builtins::value::RecordState,
    left: &KeyOrder,
    unfiltered: bool,
) -> bool {
    let n = schema.node(node);
    let view = crate::views::property_view(n.source_view.as_deref().unwrap_or(""));
    let view = crate::views::view_clauses(&view);
    let (Some(place), Some(link), Some(occurs)) = (place(schema, node), link(n), occurs(n)) else {
        return false;
    };
    if !view.order || view.sorting || !normal_table(schema, n) {
        return false;
    }
    let (key, adhoc, ascending, field_descending) = left;
    let cell_record = adhoc.is_none() && *field_descending == 0 && unfiltered && !r.marked_only && r.company.is_none();
    if !cell_record {
        return false;
    }
    let after = siblings_after(schema, node);
    // The elements of the V cells, and the MaxOccurs = Once one of Linked_DescV_None (its `TabLF_OO_*` rows). Its
    // MaxOccurs = Unbounded one is refused before the first row (`assume_min_once_line_source`).
    let v_cell = occurs == Occurs::Neither && triggers_are(n, &[PRE]) && after.is_empty();
    let linked_cell = *key == 0
        && *ascending
        && occurs == Occurs::OnceOnce
        && triggers_are(n, &[ROW])
        && matches!(after[..], [text] if logged_text(schema, text));
    let (temporary, descending) = (n.use_temporary, !r.ascending);
    match (place, link, temporary, descending, view.filters) {
        // V_TopDesc, V_TopWhere
        (Place::Root, Link::None, false, true, _) => v_cell,
        // V_TopAsc
        (Place::Root, Link::None, false, false, false) => v_cell,
        // V_TopTemp
        (Place::Root, Link::None, true, true, false) => v_cell,
        // V_NoLink, V_LinkNoFields
        (Place::Table, Link::None | Link::Table, false, true, false) => v_cell,
        // V_LinkWhere
        (Place::Table, Link::Fields, false, true, true) => v_cell,
        // V_LinkFields, Linked_DescV_None
        (Place::Table, Link::Fields, false, true, false) => v_cell || linked_cell,
        _ => false,
    }
}

/// The place of table element `node`, `None` when its parent is not the one of the cells: a root text element, or a table element
/// that itself stands in such a place, each without occurrences; the table element also without a link.
fn place(schema: &Schema, node: usize) -> Option<Place> {
    let parent = schema.node(node).parent?;
    let p = schema.node(parent);
    if occurs(p) != Some(Occurs::Neither) {
        return None;
    }
    match p.kind {
        ir::XmlNodeKind::Text if p.parent.is_none() => Some(Place::Root),
        ir::XmlNodeKind::Table if plain_table(schema, p) && matches!(link(p), Some(Link::None)) => {
            place(schema, parent).map(|_| Place::Table)
        }
        _ => None,
    }
}

/// The link of element `n`, `None` when LinkTable does not name its parent.
fn link(n: &ir::XmlNode) -> Option<Link> {
    match n.link_node {
        None => Some(Link::None),
        l if l != n.parent => None,
        Some(_) if n.link_fields.is_empty() => Some(Link::Table),
        Some(_) => Some(Link::Fields),
    }
}

fn occurs(n: &ir::XmlNode) -> Option<Occurs> {
    match (n.min_zero, n.min_once, n.max_unbounded) {
        (false, false, None) => Some(Occurs::Neither),
        (true, false, None) => Some(Occurs::Zero),
        (false, true, Some(false)) => Some(Occurs::OnceOnce),
        (false, true, Some(true)) => Some(Occurs::OnceUnbounded),
        _ => None,
    }
}

/// Whether element `n` stands on a table of an app with `TableType = Normal`.
fn normal_table(schema: &Schema, n: &ir::XmlNode) -> bool {
    n.table.is_some_and(|t| schema.engine.is_normal_table_of_an_app(t))
}

/// Whether element `n` is a table element on the rows of a normal database table, without a SourceTableView.
fn plain_table(schema: &Schema, n: &ir::XmlNode) -> bool {
    normal_table(schema, n) && !n.use_temporary && n.source_view.is_none()
}

fn triggers_are(n: &ir::XmlNode, names: &[&str]) -> bool {
    n.triggers.len() == names.len() && names.iter().all(|t| n.triggers.iter().any(|(name, _)| name == t))
}

fn siblings_after(schema: &Schema, node: usize) -> Vec<usize> {
    let siblings = schema.node(node).parent.map(|p| schema.children(p)).unwrap_or_default();
    siblings.into_iter().skip_while(|&s| s != node).skip(1).collect()
}

/// A text element without children and with OnBeforePassVariable.
fn logged_text(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    n.kind == ir::XmlNodeKind::Text
        && occurs(n) == Some(Occurs::Neither)
        && triggers_are(n, &["onbeforepassvariable"])
        && schema.children(node).is_empty()
}

/// Whether sibling `node` is one of those the cells have after a breaking element.
fn passed_over(schema: &Schema, node: usize) -> bool {
    let n = schema.node(node);
    match n.kind {
        // The container of B_ZeroNT_C, the text elements of every cell.
        ir::XmlNodeKind::Text if n.triggers.is_empty() && occurs(n) == Some(Occurs::Neither) => {
            let below = schema.children(node);
            !below.is_empty() && below.iter().all(|&c| logged_text(schema, c))
        }
        ir::XmlNodeKind::Text => logged_text(schema, node),
        // B_FTD_C (right after the breaking element), B_TTFD_C
        ir::XmlNodeKind::Field => {
            occurs(n) == Some(Occurs::Neither)
                && triggers_are(n, &["onbeforepassfield"])
                && schema.children(node).is_empty()
        }
        // B_DT_C, B_TTFD_C, B_LinkTTFD_C
        ir::XmlNodeKind::Table => {
            plain_table(schema, n)
                && matches!(link(n), Some(Link::None | Link::Fields))
                && occurs(n) == Some(Occurs::OnceUnbounded)
                && triggers_are(n, &[PRE, ROW])
        }
        ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr => false,
    }
}
