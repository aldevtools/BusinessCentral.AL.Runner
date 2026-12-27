//! Which served pages with literal controls (`carries_literal`: Editable = true, Visible = false or Style = None on a
//! field control) a pinned cell measures (`Session::literal_layout_pinned`, asked at the open by
//! `coded_open_on_empty_view`). Such a page runs clean; every other page main's gate or the walk serves keeps the
//! assumption `list-new-line-extra-code-coded-literal-properties`. This module serves and refuses nothing:
//! `coded_extra_shape_as` and `sorted_literal_relation_page_served` decide that.
//!
//! What decides is where the literal controls stand among the field controls, on each family of pages the cells measure
//! (`Family`): unsorted or sorted (a SourceTableView on "Sort No."), no TableRelation or one on the landing control
//! (Name) or the later control (Value), whether the page carries its own property kind of
//! ListNewLineExtraCodeCodedPageProperties.al (Caption, Editable, Extensible), and whether its line table has "Style Text"
//! (the kind-set tables and those of the pages with the page's kind but the relation pages). Beside that these are compared with the
//! cells by equality: the properties of the page, its controls and its part pages with their values (`facts`; only the
//! text of a Caption, ToolTip or obsolete reason or tag is not; the source table and each TableRelation are compared as
//! a table and as conditions, `relation_as_cells`), each control's binding and the names of its triggers, that every field control
//! stands in the repeater, and the source table (`table_as_cells`, `table_as_plain`). Code bodies are not compared, nor
//! the area a part or action stands in. The field controls are Name, Note, Mark, Value, Shown, Status, then Checked on the later-relation
//! pages, then Kind (on the page's Text variable), and the literal controls: Remark (Editable = true with Style = None,
//! or one of them) and Hint (Visible = false with Editable = true, or Visible = false alone). The measured layouts
//! (`measured`), all in the pinned corpus:
//! - unsorted, without the page's kind: ListNewLineExtraCodeCodedLiteralProperties.al (corpus pull request 1692, merged
//!   at 7a22983b, LT NZ6 Tests :815), the pair after the last control and Editable, Style or Visible alone there;
//!   ListNewLineExtraCodeCodedLiteralPropertiesValidate.al (1754, merged at 00ce4f82, LT NY2 Tests :860), the same with
//!   an OnValidate on the literal controls; ListNewLineExtraCodeCodedPagePropertiesLiteralKinds.al (1871, merged at
//!   38dee04e, LT NB1 Tests :6243), the pair before Name, right after Value, before Value, and split before Name and
//!   after the last;
//! - unsorted, with it: 1871 LT NA1 Tests :1082, each literal shape and the pair right before Value;
//! - unsorted, beside a TableRelation, with the page's kind:
//!   ListNewLineExtraCodeCodedLiteralPropertiesBesideRelation.al (1857, merged at 124f9d16, LT NJ1 Tests :566, LT NJ2
//!   Tests :1165), the Remark pair right before Value; 1871 LT NB5 Tests :9081 and LT NB6 Tests :10122, before Name,
//!   right after Value and after the last;
//! - sorted, without the kind: ListNewLineExtraCodeCodedSortedViewLiteralProperties.al (1847, merged at 53be43f8, LT NS6
//!   Tests :844, LT NS7 Tests :1880), 1692's and 1754's shapes after the last control;
//!   ListNewLineExtraCodeCodedSortedViewPagePropertiesLiteralKinds.al (1872, merged at cb79aaaf, LT NB3 Tests :6292),
//!   the pair before Name, before and right after Value and split;
//! - sorted, with it: 1872 LT NA2 Tests :1092, each shape right before Value;
//!   ListNewLineExtraCodeCodedSortedViewLiteralKindSets.al (1923, merged at 8a836467, LT SA0 One Kind Tests :29681), the
//!   pair before Name, right after Value, between Shown and Status, after the last and split;
//!   ListNewLineExtraCodeCodedSortedViewLiteralKindSetsSlots.al (1968, merged at 5785dc6a42, LT SB0 One Kind Tests
//!   :12960), the pair in the slots those leave;
//! - sorted, beside a TableRelation: the walk's pages (`literal_relation_page_pinned`).
//!
//! Assumed although cells measure them: the pages with a property kind of the field controls, the actions or the parts
//! (1871, 1852, 1847, 1923, 1968). Their properties and part fields are expressions, which this module does not compare.
//! Not measured, and so assumed (al-runner issue 10348): every other slot, shape and fact.

use super::code_inserted_coded::{LiteralSet, text_global};
use super::code_inserted_literal_relation::{
    base_type, line_fields, name_is, part_controls_as_base, table_as_plain, variable_set_true_on_open,
};
use super::*;

/// The family of a page with literal controls whose cells measure the same layouts: sorted or not, where its
/// TableRelation stands, and its property kinds.
#[derive(Clone, Copy, PartialEq, Eq)]
struct Family {
    sorted: bool,
    relation: Relation,
    /// Whether the page carries its own property kind (`WHOLE_PAGE`).
    page: bool,
    /// Whether the line table has the "Style Text" field.
    styled: bool,
}

/// Where the one TableRelation of a page stands: nowhere, on the landing control Name, on the later control Value.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Relation {
    None,
    Landing,
    Later,
}

/// Where the literal controls stand: one control, or the pair, at a gap of the other field controls (0 before the
/// first, `len` after the last); `validate` when the literal controls carry an OnValidate of their own.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Layout {
    Single {
        set: LiteralSet,
        validate: bool,
        gap: usize,
    },
    Pair {
        validate: bool,
        first: usize,
        second: usize,
    },
}

/// The field controls of the cells' pages beside the literal controls, by the field (or page variable) they show.
const BASE: [&str; 7] = ["Name", "Note", "Mark", "Value", "Shown", "Status", "Kind"];
/// On the later-relation pages, Checked before Kind (1857 LT NJ2 Lines :1014).
const BASE_CHECKED: [&str; 8] = ["Name", "Note", "Mark", "Value", "Shown", "Status", "Checked", "Kind"];

/// The gap right before the Value control.
const BEFORE_VALUE: usize = 3;
/// The gap right after the Value control.
const AFTER_VALUE: usize = 4;

impl Session {
    /// Whether the literal controls of host `st`, a page `coded_extra_shape` serves, stand as a pinned cell has them
    /// (the module header). Asked only for a page with literal controls.
    pub(super) fn literal_layout_pinned(&self, st: &St) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(st))?;
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let mut properties = page_facts(&engine.program.objects[object].properties);
        let view = properties.iter().position(|p| p == SORT_VIEW);
        if engine.object_facts[object].has_source_table_view && view.is_none() {
            return Ok(false);
        }
        let sorted = view.inspect(|&at| drop(properties.remove(at))).is_some();
        let related: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| c.prop("tablerelation").is_some())
            .collect();
        if sorted && !related.is_empty() {
            return self.literal_relation_page_pinned(st);
        }
        let field_named = |c: &ir::Control, name: &str| match c.binding {
            ir::Binding::Field(f) => table.fields.get(f).is_some_and(|d| d.name.eq_ignore_ascii_case(name)),
            _ => false,
        };
        let relation = match related.as_slice() {
            [] => Relation::None,
            [c] if field_named(c, "Name") && facts(c) == RELATED_LANDING && relation_as_cells(&engine, c, true) => {
                Relation::Landing
            }
            [c] if field_named(c, "Value") && related_later(&engine, object, c) => Relation::Later,
            _ => return Ok(false),
        };
        let Some(kind) = self.page_kind(st, &engine, page, &properties, !related.is_empty())? else {
            return Ok(false);
        };
        let base: &[&str] = match relation {
            Relation::Later => &BASE_CHECKED,
            _ => &BASE,
        };
        let declared = Self::declared_table(&engine, &table);
        if !table_as_cells(&engine, &table, declared, sorted, relation) {
            return Ok(false);
        }
        let Some(layout) = layout(&engine, object, page, &table, base) else {
            return Ok(false);
        };
        Ok(measured(
            Family {
                sorted,
                relation,
                page: kind,
                styled: table.fields.iter().any(|d| name_is(&d.name, "Style Text")),
            },
            layout,
            base.len(),
        ))
    }

    /// Whether host `st` carries the page's own property kind, when everything on it beside its literal and related
    /// controls' places is as the cells have it: `None`, and the page keeps the assumption, for any other page. The
    /// page's properties are `PLAIN_PAGE`'s or `WHOLE_PAGE`'s, the latter with the repeater's Caption and
    /// IndentationColumn unless a control carries a TableRelation (`related`; 1857 LT NJ1 Lines :271). The other field
    /// controls, the actions and the FactBox parts are those of the cells without a property kind of their own.
    fn page_kind(
        &self,
        st: &St,
        engine: &crate::Engine,
        page: &ir::Page,
        properties: &[String],
        related: bool,
    ) -> Result<Option<bool>, Signal> {
        let page_kind = match properties {
            p if p == PLAIN_PAGE => false,
            p if p == WHOLE_PAGE => true,
            _ => return Ok(None),
        };
        let Some(repeater) = page.controls.iter().find(|c| c.kind == ir::ControlKind::Repeater) else {
            return Ok(None);
        };
        let wanted: &[&str] = if page_kind && !related {
            &["caption", "indentationcolumn=0"]
        } else {
            &[]
        };
        let fields = page.controls.iter().filter(|c| {
            c.kind == ir::ControlKind::Field && !Self::carries_literal(c) && c.prop("tablerelation").is_none()
        });
        let plain_fields = fields.into_iter().all(|c| {
            let want: &[&str] = if name_is(&c.name, "Kind") {
                &["applicationarea=all", "editable=false"]
            } else {
                AREA
            };
            facts(c) == want
        });
        let repeater_ok = facts(repeater) == wanted && repeater.triggers.is_empty();
        let plain = repeater_ok
            && plain_fields
            && fields_in_repeater(page)
            && plain_actions(page)
            && self.plain_parts(st, engine, page, false)?;
        Ok(plain.then_some(page_kind))
    }

    /// Whether host `st`, a sorted page with a TableRelation the walk takes, has around its field controls what 1901's
    /// pages have, in the values the walk does not compare: the page's properties (`PLAIN_PAGE` or `WHOLE_PAGE` beside the
    /// view), every field control in the repeater, and the FactBox parts (`plain_parts`, a part page with a Caption as the
    /// walk counts it).
    pub(super) fn relation_frame_as_cells(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let mut properties = page_facts(&engine.program.objects[object].properties);
        properties.retain(|p| p != SORT_VIEW);
        let plain_page = properties == PLAIN_PAGE || properties == WHOLE_PAGE;
        let related = page.controls.iter().filter(|c| c.prop("tablerelation").is_some());
        let relations = related
            .into_iter()
            .all(|c| relation_as_cells(&engine, c, name_is(&c.name, "Name")));
        Ok(plain_page && relations && fields_in_repeater(page) && self.plain_parts(st, &engine, page, true)?)
    }

    /// Whether the FactBox parts of host `st` are the three of the cells' pages (1871 LT NA1 Plain Info :319, Plain
    /// Picture :344, Plain Usage :376): each over the host's table, linked on its key, with ApplicationArea = All alone
    /// on every control, each bound as `part_controls_as_base` has it, and no systempart (or other dropped part, `dropped_parts`) beside them. A part page may carry a
    /// Caption when `captioned`.
    fn plain_parts(&self, st: &St, engine: &crate::Engine, page: &ir::Page, captioned: bool) -> Result<bool, Signal> {
        let parts = st.borrow().parts.clone();
        if parts.len() != 3 || page.dropped_parts != 0 {
            return Ok(false);
        }
        let line = self.table(&self.page_rec(st))?.object;
        for (i, (idx, part)) in parts.iter().enumerate() {
            let object = part.borrow().object as usize;
            let table = self.table(&self.page_rec(part))?;
            let controls = page_of(engine, part).controls.iter().all(|c| {
                let code: &[&str] = if c.kind == ir::ControlKind::Action {
                    &["onaction"]
                } else {
                    &[]
                };
                facts(c) == AREA && triggers(c) == code
            });
            let mut properties = page_facts(&engine.program.objects[object].properties);
            properties.retain(|p| !(captioned && p == "caption"));
            let plain = facts(&page.controls[*idx]) == ["applicationarea=all", LINK]
                && properties == ["pagetype=cardpart", "sourcetable"]
                && table.object == line
                && controls
                && part_controls_as_base(engine, object, &table, i);
            if !plain {
                return Ok(false);
            }
        }
        Ok(true)
    }
}

/// Whether every field control of `page` stands in its repeater, as on every cell's page.
fn fields_in_repeater(page: &ir::Page) -> bool {
    let repeater = page.controls.iter().position(|c| c.kind == ir::ControlKind::Repeater);
    page.controls
        .iter()
        .filter(|c| c.kind == ir::ControlKind::Field)
        .all(|c| repeater.is_some() && c.parent == repeater)
}

/// The related control of the landing pages (1857 LT NJ1 Lines :271); its TableRelation is main's gate's.
const RELATED_LANDING: &[&str] = &[
    "applicationarea=all",
    "styleexpr=rec.status",
    "tablerelation",
    "tooltip",
];

/// The one SourceTableView of the cells' sorted pages, as `page_facts` writes it (1847 LT NS8).
const SORT_VIEW: &str = "sourcetableview=sorting(\"sort no.\") order(ascending)";

/// The page properties of the cells' pages without the page's own kind (`page_facts`, the SourceTableView aside).
const PLAIN_PAGE: &[&str] = &[
    "applicationarea=all",
    "autosplitkey=true",
    "pagetype=list",
    "sourcetable",
    "usagecategory=none",
];
/// With it: Caption, Editable = true and Extensible = false (1871 LT NA1 Page Pair Lines :1814-:1823).
const WHOLE_PAGE: &[&str] = &[
    "applicationarea=all",
    "autosplitkey=true",
    "caption",
    "editable=true",
    "extensible=false",
    "pagetype=list",
    "sourcetable",
    "usagecategory=none",
];

/// ApplicationArea = All alone, as most controls of the cells carry it.
const AREA: &[&str] = &["applicationarea=all"];
/// The SubPageLink of the three FactBoxes.
const LINK: &str = "subpagelink=\"group code\" = field(\"group code\"), \"entry no.\" = field(\"entry no.\")";

/// Whether the actions of `page` are those of the cells without the actions' kind: MarkLine and ClearNote with
/// ApplicationArea = All and an OnAction (1692 :324-:343), no group and no actionref.
fn plain_actions(page: &ir::Page) -> bool {
    let mut names = Vec::new();
    page.controls
        .iter()
        .filter(|c| matches!(c.kind, ir::ControlKind::Action | ir::ControlKind::ActionGroup))
        .all(|c| {
            names.push(c.name.as_str());
            c.kind == ir::ControlKind::Action
                && c.action_ref.is_none()
                && facts(c) == AREA
                && triggers(c) == ["onaction"]
        })
        && names.len() == 2
        && name_is(names[0], "MarkLine")
        && name_is(names[1], "ClearNote")
}

/// The trigger names of control `c`.
fn triggers(c: &ir::Control) -> Vec<&str> {
    c.triggers.iter().map(|(n, _)| n.as_str()).collect()
}

/// Whether `c`, the related control of the later-relation pages, carries the properties of 1857 LT NJ2 Lines :1014:
/// ApplicationArea = All, its TableRelation (main's gate compares it), a ToolTip, Lookup = false and an Editable
/// variable set true once in OnOpenPage (`variable_set_true_on_open`).
fn related_later(engine: &crate::Engine, object: usize, c: &ir::Control) -> bool {
    facts(c)
        == [
            "applicationarea=all",
            "editable=?",
            "lookup=false",
            "tablerelation",
            "tooltip",
        ]
        && c.prop("editable")
            .is_some_and(|v| variable_set_true_on_open(engine, object, v))
        && relation_as_cells(engine, c, false)
}

/// Whether the TableRelation of `c` is one the cells declare: on the landing control the related Name field, with no
/// filter or `where(Blocked = const(false))` (1857 LT NJ1, 1901 LT NT8 and its Plain Lines); on the later control the
/// related Value field, linked on "Group Code" and "Entry No." with `Active = const(true)` (1857 LT NJ2).
fn relation_as_cells(engine: &crate::Engine, c: &ir::Control, landing: bool) -> bool {
    let Some((related, target, conditions)) = super::relation_lookup::control_relation_target(engine, c) else {
        return false;
    };
    let conditions: Vec<(&str, &str, &str)> = conditions
        .iter()
        .map(|(field, kind, value)| (field.as_str(), kind.as_str(), value.as_str()))
        .collect();
    let target = related.fields.get(target).map(|d| d.name.as_str());
    let is = |want: &[(&str, &str, &str)]| {
        conditions.len() == want.len()
            && conditions
                .iter()
                .zip(want)
                .all(|(a, b)| name_is(a.0, b.0) && a.1 == b.1 && a.2.trim_matches('"').eq_ignore_ascii_case(b.2))
    };
    if landing {
        target.is_some_and(|n| name_is(n, "Name")) && (is(&[]) || is(&[("Blocked", "const", "false")]))
    } else {
        target.is_some_and(|n| name_is(n, "Value"))
            && is(&[
                ("Group Code", "field", "Group Code"),
                ("Line Entry No.", "field", "Entry No."),
                ("Active", "const", "true"),
            ])
    }
}

/// The property names whose value is text no step reads, or an object `coded_extra_shape` compares itself.
const ANY_VALUE: [&str; 6] = [
    "caption",
    "tooltip",
    "obsoletereason",
    "obsoletetag",
    "sourcetable",
    "tablerelation",
];

/// Property `name` with the value `text` as the cells are compared: `name=value` in lower case, or the name alone for
/// `ANY_VALUE`.
fn fact(name: &str, text: &str) -> String {
    let name = name.to_ascii_lowercase();
    if ANY_VALUE.contains(&name.as_str()) {
        return name;
    }
    let value = text.trim().trim_matches('\'').to_ascii_lowercase();
    format!("{name}={value}")
}

/// The properties of a page as `fact`s, sorted.
fn page_facts(properties: &[(String, String)]) -> Vec<String> {
    let mut facts: Vec<String> = properties.iter().map(|(k, v)| fact(k, v)).collect();
    facts.sort_unstable();
    facts
}

/// The properties of control `c` as `fact`s, sorted. An expression is written `?`: the one the cells compared here have
/// is `related_later`'s.
fn facts(c: &ir::Control) -> Vec<String> {
    let mut facts: Vec<String> = c
        .props
        .iter()
        .map(|(k, v)| match v {
            ir::PropVal::Lit(text) => fact(k, text),
            ir::PropVal::Routine(_) | ir::PropVal::Ext(..) => fact(k, "?"),
        })
        .collect();
    facts.sort_unstable();
    facts
}

/// Whether the source table of the page is a line table of the cells (`line_fields`, `base_type`): the fields of the
/// pages of its family, "Style Text" after Status in the tables that have it (1871 LT NB2 Line, where "Sort No." then
/// stands before Remark; after Hint without it, 1847's sorted pages), and an OnValidate on
/// Name, and on Value where the later control carries the TableRelation (1857 LT NJ2 Line), and on no other field.
fn table_as_cells(
    engine: &crate::Engine,
    table: &al_data::TableDef,
    declared: &al_data::TableDef,
    sorted: bool,
    relation: Relation,
) -> bool {
    let styled = table.fields.iter().any(|d| name_is(&d.name, "Style Text"));
    let names: Vec<&'static str> = [
        ("Group Code", true),
        ("Entry No.", true),
        ("Name", true),
        ("Note", true),
        ("Mark", true),
        ("Value", true),
        ("Shown", true),
        ("Status", true),
        ("Checked", relation == Relation::Later),
        ("Style Text", styled),
        ("Sort No.", sorted && styled),
        ("Remark", true),
        ("Hint", relation == Relation::None),
        ("Sort No.", sorted && !styled),
    ]
    .into_iter()
    .filter_map(|(name, has)| has.then_some(name))
    .collect();
    table_as_plain(engine, table)
        && line_fields(engine, table, declared, &names).is_some_and(|fields| {
            fields.into_iter().all(|(name, d, field)| {
                let validated = name == "Name" || (name == "Value" && relation == Relation::Later);
                base_type(name, &d.ty) && field.on_validate.is_some() == validated
            })
        })
}

/// Where the literal controls of `page` (object `object`, over `table`) stand among its other field controls, when
/// those are `base` in its order and the literal controls are Remark and Hint as the cells have them (the module
/// header).
fn layout(
    engine: &crate::Engine,
    object: usize,
    page: &ir::Page,
    table: &al_data::TableDef,
    base: &[&str],
) -> Option<Layout> {
    let globals = &engine.program.objects[object].globals;
    let mut others = 0;
    let mut literals = Vec::new();
    for c in page.controls.iter().filter(|c| c.kind == ir::ControlKind::Field) {
        let shown = match c.binding {
            ir::Binding::Field(f) => table.fields.get(f).map(|d| (d.name.as_str(), Some(f))),
            // Kind shows an unbounded Text variable of the page (1692 :295, :375).
            ir::Binding::Var(g) if text_global(&engine.program, object, g) => {
                globals.get(g).map(|g| (g.name.as_str(), None))
            }
            _ => None,
        };
        let (name, field) = shown?;
        let name = name.trim().trim_matches('"');
        if Session::carries_literal(c) {
            let set = Session::literal_set(c)?;
            let want = match set {
                LiteralSet::EditableStyle | LiteralSet::Editable | LiteralSet::Style => "Remark",
                LiteralSet::HiddenEditable | LiteralSet::Hidden => "Hint",
            };
            let validate = match c.triggers.as_slice() {
                [] => false,
                [(n, _)] if n == "onvalidate" => true,
                _ => return None,
            };
            let own: &[&str] = match set {
                LiteralSet::EditableStyle => &["applicationarea=all", "editable=true", "style=none"],
                LiteralSet::Editable => &["applicationarea=all", "editable=true"],
                LiteralSet::Style => &["applicationarea=all", "style=none"],
                LiteralSet::HiddenEditable => &["applicationarea=all", "editable=true", "visible=false"],
                LiteralSet::Hidden => &["applicationarea=all", "visible=false"],
            };
            if !(name.eq_ignore_ascii_case(want) && field.is_some() && facts(c) == own) {
                return None;
            }
            literals.push((set, validate, others));
        } else {
            let want = base.get(others)?;
            let bound = match field {
                Some(_) => *want != "Kind",
                None => *want == "Kind",
            };
            let code: &[&str] = if matches!(*want, "Name" | "Value") {
                &["onvalidate"]
            } else {
                &[]
            };
            let coded = c.triggers.iter().map(|(n, _)| n.as_str()).eq(code.iter().copied());
            if !(bound && coded && name.eq_ignore_ascii_case(want)) {
                return None;
            }
            others += 1;
        }
    }
    if others != base.len() {
        return None;
    }
    match literals.as_slice() {
        [(set, validate, gap)] => Some(Layout::Single {
            set: *set,
            validate: *validate,
            gap: *gap,
        }),
        [
            (LiteralSet::EditableStyle, v1, first),
            (LiteralSet::HiddenEditable, v2, second),
        ] if v1 == v2 => Some(Layout::Pair {
            validate: *v1,
            first: *first,
            second: *second,
        }),
        _ => None,
    }
}

/// Whether `layout` on a page of `family`, whose other field controls are `last` many, is one the cells measure (the
/// module header).
fn measured(family: Family, layout: Layout, last: usize) -> bool {
    use LiteralSet::{Editable, EditableStyle, Hidden, Style};
    // Editable = true, Style = None or Visible = false alone after the last control, with or without an OnValidate:
    // 1692 :390, :532, :674 and 1754's pages on the unsorted page, 1847 LT NS6 and LT NS7 on the sorted one.
    let alone_last = |set: LiteralSet, gap: usize| matches!(set, Editable | Style | Hidden) && gap == last;
    // Each shape right before Value with a kind: 1871 LT NA1, 1852, 1872 LT NA2, 1847 LT NS8, 1923 LT SA0; an
    // OnValidate only on the Remark pair alone.
    let alone_before_value = |set: LiteralSet, validate: bool, gap: usize| {
        gap == BEFORE_VALUE && (!validate || set == EditableStyle) && set != LiteralSet::HiddenEditable
    };
    // The pair in 1871's and 1872's slots: before Name, right before and after Value, after the last, split first and
    // last.
    let pair_slots = |first: usize, second: usize| {
        (first == second && [0, BEFORE_VALUE, AFTER_VALUE, last].contains(&first)) || (first, second) == (0, last)
    };
    // The slots 1923 and 1968 fill on the kind-set pages, whose table has "Style Text": the other gaps.
    let other_slots = |first: usize, second: usize| first == second && [1, 2, 5, 6].contains(&first);
    match (family.sorted, family.relation, family.page, family.styled, layout) {
        // The unsorted pages without a kind and the sorted pages of 1847 and 1872: no "Style Text".
        (_, Relation::None, false, false, Layout::Single { set, gap, .. }) => alone_last(set, gap),
        (
            _,
            Relation::None,
            false,
            false,
            Layout::Pair {
                validate,
                first,
                second,
            },
        ) => {
            if validate {
                // With OnValidates of their own after the last control only (1754, 1847 LT NS7).
                first == last && second == last
            } else {
                pair_slots(first, second)
            }
        }
        // The pages of 1923 and 1968 with no property kind (sorted).
        (
            true,
            Relation::None,
            false,
            true,
            Layout::Pair {
                validate,
                first,
                second,
            },
        ) => !validate && other_slots(first, second),
        // With the page's own kind: the table has "Style Text" (1871 LT NA1, 1872 LT NA2, 1923, 1968).
        (_, Relation::None, true, true, Layout::Single { set, validate, gap }) => {
            alone_before_value(set, validate, gap)
        }
        (
            false,
            Relation::None,
            true,
            true,
            Layout::Pair {
                validate,
                first,
                second,
            },
        ) => !validate && first == BEFORE_VALUE && second == BEFORE_VALUE,
        (
            true,
            Relation::None,
            true,
            true,
            Layout::Pair {
                validate,
                first,
                second,
            },
        ) => !validate && (first == second || (first, second) == (0, last)),
        // The Remark pair beside a TableRelation on the page with its own kind: 1857 right before Value, 1871 LT NB5
        // and LT NB6 before Name, right after Value and after the last control.
        (
            false,
            Relation::Landing | Relation::Later,
            true,
            false,
            Layout::Single {
                set: EditableStyle,
                validate: false,
                gap,
            },
        ) => [0, BEFORE_VALUE, AFTER_VALUE, last].contains(&gap),
        _ => false,
    }
}
