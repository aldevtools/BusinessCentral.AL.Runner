//! Which served pages with literal controls (`carries_literal`: Editable = true, Visible = false or Style = None on a
//! field control) a pinned cell measures (`Session::literal_layout_pinned`, asked at the open by
//! `coded_open_on_empty_view`). Such a page runs clean; every other page main's gate or the walk serves keeps the
//! assumption `list-new-line-extra-code-coded-literal-properties`. This module serves and refuses nothing:
//! `coded_extra_shape_as` and `sorted_literal_relation_page_served` decide that.
//!
//! What decides is where the literal controls stand among the field controls, on each family of pages the cells measure
//! (`Family`): unsorted or sorted (a SourceTableView on one field), no TableRelation or one on the landing control
//! (Name) or the later control (Value), and which kinds of the page properties of
//! ListNewLineExtraCodeCodedPageProperties.al the page carries (`Kinds`: the page's own, the field controls', the
//! actions', the parts'), each whole as the cells carry it or not at all. Every property is compared with its value
//! (`facts`; only the text of a Caption, ToolTip or obsolete property is not), every field and part page control with
//! its triggers, and the source table with the cells' line table (`table_as_cells`). The field
//! controls are the cells' (`layout`): Name, Note, Mark, Value, Shown, Status, then EntryNo on the pages with the field
//! controls' kind or Checked on the later-relation pages, then Kind, each bound to the field of its name (Kind to the
//! page's Text variable), and the literal controls: Remark (Editable = true with Style = None, or one of them) and Hint
//! (Visible = false with Editable = true, or Visible = false alone), on the fields of their names. The measured layouts (`measured`), all in the pinned corpus:
//! - unsorted, no kind: ListNewLineExtraCodeCodedLiteralProperties.al (corpus pull request 1692, merged at 7a22983b, LT
//!   NZ6 Tests :815), the pair after the last control and Editable, Style or Visible alone there;
//!   ListNewLineExtraCodeCodedLiteralPropertiesValidate.al (1754, merged at 00ce4f82, LT NY2 Tests :860), the same with
//!   an OnValidate on the literal controls; ListNewLineExtraCodeCodedPagePropertiesLiteralKinds.al (1871, merged at
//!   38dee04e, LT NB1 Tests :6243), the pair before Name, right after Value, before Value, and split before Name and
//!   after the last;
//! - unsorted, one kind: 1871 LT NA1 Tests :1082, each literal shape right before Value;
//! - unsorted, every kind: ListNewLineExtraCodeCodedPagePropertiesLiteralProperties.al (1852, merged at 7d1cc8e3, LT
//!   NQ6 Tests :533), each shape right before Value; 1871 LT NB2 Tests :7528, the pair in 1871's other slots;
//! - unsorted, beside a TableRelation, with the page's own kind:
//!   ListNewLineExtraCodeCodedLiteralPropertiesBesideRelation.al (1857, merged at 124f9d16, LT NJ1 Tests :566, LT NJ2
//!   Tests :1165), the Remark pair right before Value; 1871 LT NB5 Tests :9081 and LT NB6 Tests :10122, before Name,
//!   right after Value and after the last;
//! - sorted, no kind: ListNewLineExtraCodeCodedSortedViewLiteralProperties.al (1847, merged at 53be43f8, LT NS6 Tests
//!   :844, LT NS7 Tests :1880), 1692's and 1754's shapes after the last control;
//!   ListNewLineExtraCodeCodedSortedViewPagePropertiesLiteralKinds.al (1872, merged at cb79aaaf, LT NB3 Tests :6292),
//!   the pair before Name, before and right after Value and split;
//! - sorted, one kind: 1872 LT NA2 Tests :1092, each shape right before Value;
//! - sorted, every kind: 1847 LT NS8 Tests :2580, each shape right before Value; 1872 LT NB4 Tests :7597, the pair
//!   before Name, before and right after Value, after the last and split;
//! - sorted, every set of kinds: ListNewLineExtraCodeCodedSortedViewLiteralKindSets.al (1923, merged at 8a836467, LT
//!   SA0 PC to CAF Tests :2561-:25947, LT SA0 One Kind Tests :29681, LT SA0 No Or Every Tests :30686), each shape right
//!   before Value with two or three kinds, the pair before Name, right after Value, between Shown and Status, after the
//!   last and split; ListNewLineExtraCodeCodedSortedViewLiteralKindSetsSlots.al (1968, merged at 5785dc6a42, LT SB0 PC
//!   to CAF Tests :11342-:12787, LT SB0 One Kind Tests :12960, LT SB0 No Or Every Tests :13385), the pair in the slots
//!   those leave: between Name and Note, between Note and Mark, and after Status (before and after EntryNo where it
//!   stands);
//! - sorted, beside a TableRelation: the walk's pages (`literal_relation_page_pinned`).
//!
//! Not measured, and so assumed (al-runner issue 10348): the pair split over two slots other than before Name and after
//! the last control (corpus pull request 1981, merged at c8f0f8f666, not pinned yet, measures these splits on the
//! sorted pages); on the unsorted pages without a property kind or with every kind the pair between Name and Note,
//! between Note and Mark, between Shown and Status and after Status, on those with one kind the pair anywhere but right
//! before Value, and two or three kinds at all; beside a TableRelation on the unsorted page the Remark control in
//! another slot than before Name, right before or right after Value and after the last; a single literal control or the
//! pair with an OnValidate of its own elsewhere than its cells have it, and Editable = true with Style = None alone
//! without a kind; a property kind carried in part, one or some of its properties where the cells carry the whole
//! kind or none of it (`property_kinds`); any other control, field or binding.

use super::code_inserted_coded::{LiteralSet, text_global, unconverted};
use super::code_inserted_literal_relation::{base_type, line_fields, name_is};
use super::*;

/// The family of a page with literal controls whose cells measure the same layouts: sorted or not, where its
/// TableRelation stands, and its property kinds.
#[derive(Clone, Copy, PartialEq, Eq)]
struct Family {
    sorted: bool,
    relation: Relation,
    kinds: Kinds,
}

/// Where the one TableRelation of a page stands: nowhere, on the landing control Name, on the later control Value.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Relation {
    None,
    Landing,
    Later,
}

/// The kinds of the page properties of ListNewLineExtraCodeCodedPageProperties.al (:1318-:1360) a page carries: its own
/// (the whole `SORTED_WIDE_PAGE`), its field controls', its actions', its parts'.
#[derive(Clone, Copy, PartialEq, Eq, Default)]
struct Kinds {
    page: bool,
    control: bool,
    action: bool,
    part: bool,
}

impl Kinds {
    fn count(self) -> usize {
        [self.page, self.control, self.action, self.part]
            .into_iter()
            .filter(|k| *k)
            .count()
    }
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
/// With the field controls' kind, EntryNo before Kind (1871 LT NA1 Control Pair Lines :2713).
const BASE_ENTRY_NO: [&str; 8] = ["Name", "Note", "Mark", "Value", "Shown", "Status", "Entry No.", "Kind"];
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
            [c] if field_named(c, "Name") && facts(&engine, object, c) == RELATED_LANDING => Relation::Landing,
            [c] if field_named(c, "Value") && facts(&engine, object, c) == RELATED_LATER => Relation::Later,
            _ => return Ok(false),
        };
        let Some(kinds) = self.property_kinds(st, &engine, page, &properties, !related.is_empty()) else {
            return Ok(false);
        };
        let base: &[&str] = match (relation, kinds.control) {
            (Relation::Later, false) => &BASE_CHECKED,
            (Relation::None, true) => &BASE_ENTRY_NO,
            (_, false) => &BASE,
            _ => return Ok(false),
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
                kinds,
            },
            layout,
            base.len(),
        ))
    }

    /// The property kinds of host `st` (`Kinds`), each by equality with the pinned cells: a kind is on when the page
    /// carries the whole set of that kind as the cells' page of the kind has it (`WHOLE_FIELDS`, `WHOLE_ACTIONS`,
    /// `WHOLE_PARTS`, and the page's own: the whole `SORTED_WIDE_PAGE` with the repeater's Caption and
    /// IndentationColumn, or without them beside a TableRelation), off when it carries none of it (`PLAIN_FIELDS`,
    /// `PLAIN_ACTIONS`, `PLAIN_PARTS`, no page property and a repeater without properties). Any set in between (a part
    /// of a kind, or a plain page with one property of it, such as a part control without ApplicationArea) is no
    /// cell's: `None`, and the page keeps the assumption. `related` is whether a control carries a TableRelation; its
    /// own properties are the relation family's (`whole_set`).
    fn property_kinds(
        &self,
        st: &St,
        engine: &crate::Engine,
        page: &ir::Page,
        properties: &[String],
        related: bool,
    ) -> Option<Kinds> {
        let object = st.borrow().object as usize;
        let page_kind = match properties {
            p if p == PLAIN_PAGE => false,
            p if p == WHOLE_PAGE => true,
            _ => return None,
        };
        let repeater = page.controls.iter().find(|c| c.kind == ir::ControlKind::Repeater)?;
        let repeater_props = facts(engine, object, repeater);
        // On the unsorted and the sorted pages without a TableRelation the page's own kind comes with the repeater's
        // Caption and IndentationColumn (1871 LT NA1 Page Pair Lines :1829-:1832, 1872 and 1923 the same); beside a
        // TableRelation without them (1857 LT NJ1 Lines :271, 1871 LT NB5 and LT NB6).
        let repeater_whole = page_kind && !related;
        let wanted: &[&str] = if repeater_whole {
            &["caption", "indentationcolumn=0"]
        } else {
            &[]
        };
        if repeater_props != wanted || !repeater.triggers.is_empty() {
            return None;
        }
        let fields: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| {
                c.kind == ir::ControlKind::Field && !Self::carries_literal(c) && c.prop("tablerelation").is_none()
            })
            .collect();
        let fields: Vec<(&str, Vec<String>)> = fields
            .iter()
            .map(|c| (c.name.as_str(), facts(engine, object, c)))
            .collect();
        let control = if fields_as(&fields, &PLAIN_FIELDS, false) {
            false
        } else if fields_as(&fields, &WHOLE_FIELDS, true) {
            true
        } else {
            return None;
        };
        let actions = action_slots(engine, object, page);
        let action = if actions.as_slice() == PLAIN_ACTIONS {
            false
        } else if actions.as_slice() == WHOLE_ACTIONS {
            true
        } else {
            return None;
        };
        let parts = st.borrow().parts.clone();
        let slots: Vec<PartSlot> = parts
            .iter()
            .map(|(idx, part)| part_slot(engine, object, &page.controls[*idx], part))
            .collect();
        // The systempart beside the parts is no control of the page (`ir::Page::system_parts`): the cells' pages with the
        // parts' kind have the one Notes systempart (1871 LT NA1 Part Pair Lines :5033), those without it none (1871 LT
        // NA1 Page Pair Lines :1871-:1888, 1692 :300-:317).
        let system_parts: Vec<&str> = page.system_parts.iter().map(String::as_str).collect();
        let part = if slots.as_slice() == PLAIN_PARTS && system_parts.is_empty() {
            false
        } else if slots.as_slice() == WHOLE_PARTS && system_parts == ["notes"] {
            true
        } else {
            return None;
        };
        Some(Kinds {
            page: page_kind,
            control,
            action,
            part,
        })
    }
}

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

/// The properties of each field control beside the literal and the related ones without the field controls' kind, by
/// control: ApplicationArea = All, and Editable = false on Kind (1692 :261-:295); a control not listed carries
/// ApplicationArea = All alone.
const PLAIN_FIELDS: [(&str, &[&str]); 1] = [("Kind", &["applicationarea=all", "editable=false"])];
/// With it, on every control (1871 LT NA1 Control Pair Lines :2713-:2805; the same on 1852's, 1872's, 1923's and 1968's
/// pages with the kind).
const WHOLE_FIELDS: [(&str, &[&str]); 8] = [
    (
        "Name",
        &["applicationarea=all", "styleexpr=rec.\"style text\"", "tooltip"],
    ),
    ("Note", &["applicationarea=all", "caption", "tooltip", "visible=var"]),
    (
        "Mark",
        &["applicationarea=all", "caption", "visible=rec.status<>hidden"],
    ),
    ("Value", &["applicationarea=all", "editable=var"]),
    (
        "Shown",
        &[
            "applicationarea=all",
            "caption",
            "drilldown=false",
            "lookup=false",
            "style=strong",
        ],
    ),
    (
        "Status",
        &[
            "applicationarea=all",
            "caption",
            "obsoletereason",
            "obsoletestate=pending",
            "obsoletetag",
        ],
    ),
    (
        "EntryNo",
        &["applicationarea=all", "blankzero=true", "caption", "editable=false"],
    ),
    (
        "Kind",
        &[
            "applicationarea=all",
            "captionclass=var[1]",
            "editable=false",
            "tooltip",
        ],
    ),
];
/// The related control beside a TableRelation: on Name (1857 LT NJ1 Lines :271) and on Value (LT NJ2 Lines :1014). The
/// relation itself is main's gate's.
const RELATED_LANDING: &[&str] = &[
    "applicationarea=all",
    "styleexpr=rec.status",
    "tablerelation",
    "tooltip",
];
const RELATED_LATER: &[&str] = &[
    "applicationarea=all",
    "editable=var",
    "lookup=false",
    "tablerelation",
    "tooltip",
];

/// Whether each control of `fields` (name, `facts`) carries the properties `table` gives its name (ApplicationArea = All
/// alone for a name it does not list), and, when `every`, whether `fields` are the controls of `table`, each once.
fn fields_as(fields: &[(&str, Vec<String>)], table: &[(&str, &[&str])], every: bool) -> bool {
    let each = fields.iter().all(|(name, has)| {
        let want = table.iter().find(|(n, _)| name_is(name, n));
        has == want.map_or(&["applicationarea=all"][..], |e| e.1)
    });
    let whole = fields.len() == table.len() && table.iter().all(|(n, _)| fields.iter().any(|(m, _)| name_is(m, n)));
    each && (!every || whole)
}

/// An action-area control as the cells' kinds compare it: an action group, an action or a promoted actionref (with the
/// name of its target), its name, the name of the action group it stands in, its properties and its triggers.
struct ActionSlot<'a> {
    kind: SlotKind<'a>,
    name: &'a str,
    group: &'a str,
    props: Vec<String>,
    triggers: Vec<&'a str>,
}

/// What an action-area control is: an action group, an action, or a promoted actionref to the action named.
enum SlotKind<'a> {
    Group,
    Action,
    Ref(&'a str),
}

/// An action-area control of the cells: `group`, `action` or `ref:<target>`, its name, the action group it stands in,
/// its properties and its triggers.
type ActionCells = (
    &'static str,
    &'static str,
    &'static str,
    &'static [&'static str],
    &'static [&'static str],
);

/// The action-area controls of the cells' pages without the actions' kind: MarkLine and ClearNote with ApplicationArea
/// and an OnAction (1692 :324-:343).
const PLAIN_ACTIONS: &[ActionCells] = &[
    ("action", "MarkLine", "", &["applicationarea=all"], &["onaction"]),
    ("action", "ClearNote", "", &["applicationarea=all"], &["onaction"]),
];
/// With it: the group Process (:3940) with MarkLine (:3944) and ClearNote (:3958), Suggest in the Prompting area
/// (:3976), and the group Category_Process with MarkLine's and ClearNote's promoted actionrefs (:3991-:3995) (1871 LT
/// NA1 Action Pair Lines :3864; the same on 1852's, 1872's, 1923's and 1968's pages with the kind).
const WHOLE_ACTIONS: &[ActionCells] = &[
    ("group", "Process", "", &["caption"], &[]),
    (
        "action",
        "MarkLine",
        "Process",
        &[
            "applicationarea=all",
            "caption",
            "image=approve",
            "tooltip",
            "visible=var",
        ],
        &["onaction"],
    ),
    (
        "action",
        "ClearNote",
        "Process",
        &[
            "applicationarea=all",
            "caption",
            "enabled=var",
            "image=delete",
            "tooltip",
        ],
        &["onaction"],
    ),
    (
        "action",
        "Suggest",
        "",
        &[
            "applicationarea=all",
            "caption",
            "image=sparkle",
            "tooltip",
            "visible=var",
        ],
        &["onaction"],
    ),
    ("group", "Category_Process", "", &["caption"], &[]),
    ("ref:MarkLine", "MarkLine_Promoted", "Category_Process", &[], &[]),
    ("ref:ClearNote", "ClearNote_Promoted", "Category_Process", &[], &[]),
];

impl PartialEq<ActionCells> for ActionSlot<'_> {
    fn eq(&self, (kind, name, group, props, triggers): &ActionCells) -> bool {
        let kind_ok = match self.kind {
            SlotKind::Group => *kind == "group",
            SlotKind::Action => *kind == "action",
            SlotKind::Ref(target) => kind.strip_prefix("ref:").is_some_and(|want| name_is(target, want)),
        };
        kind_ok
            && name_is(self.name, name)
            && name_is(self.group, group)
            && self.props == *props
            && self.triggers == *triggers
    }
}

/// The action groups, actions and promoted actionrefs of `page`, in their order (`ActionSlot`).
fn action_slots<'a>(engine: &crate::Engine, object: usize, page: &'a ir::Page) -> Vec<ActionSlot<'a>> {
    let name_of = |i: Option<usize>| i.and_then(|i| page.controls.get(i)).map_or("", |c| c.name.as_str());
    page.controls
        .iter()
        .filter(|c| matches!(c.kind, ir::ControlKind::Action | ir::ControlKind::ActionGroup))
        .map(|c| {
            let group = c.parent.filter(|&p| {
                page.controls
                    .get(p)
                    .is_some_and(|g| g.kind == ir::ControlKind::ActionGroup)
            });
            let kind = match (&c.kind, &c.action_ref) {
                (ir::ControlKind::ActionGroup, _) => SlotKind::Group,
                (_, Some(ir::ActionRef::Target(t))) => SlotKind::Ref(name_of(Some(*t))),
                (_, Some(ir::ActionRef::Unresolved(_))) => SlotKind::Ref(""),
                _ => SlotKind::Action,
            };
            ActionSlot {
                kind,
                name: c.name.as_str(),
                group: name_of(group),
                props: facts(engine, object, c),
                triggers: c.triggers.iter().map(|(n, _)| n.as_str()).collect(),
            }
        })
        .collect()
}

/// A FactBox part as the cells' kinds compare it: the properties of its part control, the properties of its page, and
/// the controls of its page (kind, name, properties, triggers, and whether a bound field or variable has another name),
/// in order.
#[derive(Debug)]
struct PartSlot<'a> {
    host: Vec<String>,
    page: Vec<String>,
    controls: Vec<PartControl<'a>>,
}

/// A control of a part page: kind, name, properties, triggers, and whether it is bound to another name.
type PartControl<'a> = (ir::ControlKind, &'a str, Vec<String>, Vec<&'a str>, bool);

/// A part page's control as the cells have it: kind, name, properties, triggers.
type PartControlCells = (
    ir::ControlKind,
    &'static str,
    &'static [&'static str],
    &'static [&'static str],
);

/// A FactBox part of the cells: its part control's properties, its page's properties, and its page's controls.
type PartCells = (
    &'static [&'static str],
    &'static [&'static str],
    &'static [PartControlCells],
);

/// The properties of a part page without the parts' kind, and of a part control.
const PART_PAGE_PLAIN: &[&str] = &["pagetype=cardpart", "sourcetable"];
const LINK: &str = "subpagelink=\"group code\" = field(\"group code\"), \"entry no.\" = field(\"entry no.\")";
const PART_HOST_PLAIN: &[&str] = &["applicationarea=all", LINK];
/// The part pages' properties with the parts' kind (1871 LT NA1 Info :163-:170, LT NA1 Picture :193, LT NA1 Usage
/// :233-:240).
const PART_PAGE_WHOLE: &[&str] = &[
    "applicationarea=all",
    "caption",
    "editable=false",
    "extensible=false",
    "pagetype=cardpart",
    "sourcetable",
    "usagecategory=none",
];
const AREA: &[&str] = &["applicationarea=all"];

/// The three FactBoxes of the cells' pages without the parts' kind (1871 LT NA1 Plain Info :319, Plain Picture :344,
/// Plain Usage :376; the same parts on 1692's, 1852's and 1872's pages without the kind).
const PLAIN_PARTS: [PartCells; 3] = [
    (
        PART_HOST_PLAIN,
        PART_PAGE_PLAIN,
        &[
            (ir::ControlKind::Field, "Note", AREA, &[]),
            (ir::ControlKind::Field, "Mark", AREA, &[]),
            (ir::ControlKind::Field, "Info", AREA, &[]),
        ],
    ),
    (
        PART_HOST_PLAIN,
        PART_PAGE_PLAIN,
        &[
            (ir::ControlKind::Field, "Value", AREA, &[]),
            (ir::ControlKind::Action, "ClearValue", AREA, &["onaction"]),
        ],
    ),
    (
        PART_HOST_PLAIN,
        PART_PAGE_PLAIN,
        &[(ir::ControlKind::Field, "Usage", AREA, &[])],
    ),
];

/// With it: UpdatePropagation = SubPart on the Info part control (:5041) and no ApplicationArea on the Usage part
/// control (:5048) of 1871 LT NA1 Part Pair Lines (:4979), whose part pages carry the whole `PART_PAGE_WHOLE` and their
/// controls' Captions, ToolTips, MultiLine, ShowCaption and StyleExpr, and the Usage page a group and a second field
/// (LT NA1 Info :163, Picture :193, Usage :233); the same on 1852's, 1872's, 1923's and 1968's pages with the kind. The
/// Notes systempart beside them (:5033) is no control of the page; `property_kinds` compares it through
/// `ir::Page::system_parts`.
const WHOLE_PARTS: [PartCells; 3] = [
    (
        &["applicationarea=all", LINK, "updatepropagation=subpart"],
        PART_PAGE_WHOLE,
        &[
            (
                ir::ControlKind::Field,
                "Note",
                &["applicationarea=all", "caption", "tooltip"],
                &[],
            ),
            (
                ir::ControlKind::Field,
                "Mark",
                &["applicationarea=all", "caption", "tooltip"],
                &[],
            ),
            (
                ir::ControlKind::Field,
                "Info",
                &["applicationarea=all", "multiline=true", "showcaption=false", "tooltip"],
                &[],
            ),
        ],
    ),
    (
        PART_HOST_PLAIN,
        PART_PAGE_WHOLE,
        &[
            (
                ir::ControlKind::Field,
                "Value",
                &["applicationarea=all", "showcaption=false", "tooltip"],
                &[],
            ),
            (
                ir::ControlKind::Action,
                "ClearValue",
                &["applicationarea=all", "caption", "image=delete", "tooltip"],
                &["onaction"],
            ),
        ],
    ),
    (
        &[LINK],
        PART_PAGE_WHOLE,
        &[
            (ir::ControlKind::Group, "Counts", &["caption"], &[]),
            (
                ir::ControlKind::Field,
                "Usage",
                &["applicationarea=all", "caption", "styleexpr=usagestyle", "tooltip"],
                &["ondrilldown"],
            ),
            (
                ir::ControlKind::Field,
                "Total",
                &["applicationarea=all", "caption", "styleexpr=usagestyle", "tooltip"],
                &["__sourceset"],
            ),
        ],
    ),
];

impl PartialEq<PartCells> for PartSlot<'_> {
    fn eq(&self, (host, page, controls): &PartCells) -> bool {
        self.host == *host
            && self.page == *page
            && self.controls.len() == controls.len()
            && self
                .controls
                .iter()
                .zip(controls.iter())
                .all(|((k, n, p, t, renamed), (wk, wn, wp, wt))| {
                    k == wk && name_is(n, wn) && p == wp && t == wt && !renamed
                })
    }
}

/// Part `part` of a host (object `host_object`), shown by part control `host` (`PartSlot`).
fn part_slot<'a>(engine: &'a crate::Engine, host_object: usize, host: &'a ir::Control, part: &St) -> PartSlot<'a> {
    let object = part.borrow().object as usize;
    let program = &engine.program.objects[object];
    let fields = match program.rec_slot.and_then(|r| program.globals.get(r)).map(|g| &g.ty) {
        Some(RtType::Record(t, _)) => engine.tables.get(*t as usize).and_then(Option::as_ref),
        _ => None,
    };
    let renamed = |c: &ir::Control| match c.binding {
        ir::Binding::Field(f) => !fields
            .and_then(|t| t.fields.get(f))
            .is_some_and(|d| name_is(&c.name, &d.name)),
        ir::Binding::Var(g) => !program.globals.get(g).is_some_and(|g| name_is(&c.name, &g.name)),
        _ => false,
    };
    PartSlot {
        host: facts(engine, host_object, host),
        page: page_facts(&program.properties),
        controls: page_of(engine, part)
            .controls
            .iter()
            .map(|c| {
                let triggers = c.triggers.iter().map(|(n, _)| n.as_str()).collect();
                (
                    c.kind.clone(),
                    c.name.as_str(),
                    facts(engine, object, c),
                    triggers,
                    renamed(c),
                )
            })
            .collect(),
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

/// The properties of control `c` of object `object` as `fact`s, sorted. An expression is written by its shape: `var` (a
/// page variable), `var[1]` (its first element) or `rec.<field><>text`; any other is `?`, which no cell has.
fn facts(engine: &crate::Engine, object: usize, c: &ir::Control) -> Vec<String> {
    let mut facts: Vec<String> = c
        .props
        .iter()
        .map(|(k, v)| match v {
            ir::PropVal::Lit(text) => fact(k, text),
            ir::PropVal::Routine(r) => fact(k, &expression(engine, object, *r).unwrap_or_else(|| "?".into())),
            ir::PropVal::Ext(..) => fact(k, "?"),
        })
        .collect();
    facts.sort_unstable();
    facts
}

/// The shape of the expression routine `r` of object `object` returns (`facts`).
fn expression(engine: &crate::Engine, object: usize, r: usize) -> Option<String> {
    use ir::{BinOp, Const, Expr, Place};
    let global = |p: &Place| matches!(p, Place::Global(_));
    match Session::exit_expression(engine, object, r)? {
        Expr::Load(p) if global(p) => Some("var".into()),
        Expr::Load(Place::Index(p, at)) if global(p) => {
            matches!(at.as_slice(), [Expr::Const(Const::Integer(1))]).then(|| "var[1]".into())
        }
        Expr::Binary(BinOp::Ne, a, b) => {
            let (Expr::Load(Place::Field(base, f)), Expr::Const(Const::Text(t))) = (unconverted(a), unconverted(b))
            else {
                return None;
            };
            let o = engine.program.objects.get(object)?;
            let rec = o.rec_slot.filter(|&rec| **base == Place::Global(rec))?;
            let RtType::Record(table, _) = &o.globals.get(rec)?.ty else {
                return None;
            };
            let field = engine.tables.get(*table as usize)?.as_ref()?.fields.get(*f)?;
            Some(format!("rec.{}<>{t}", field.name))
        }
        _ => None,
    }
}

/// Whether the source table of the page is a line table of the cells (`line_fields`, `base_type`): the fields of the
/// pages of its family, "Style Text" after Status in the tables that have it (1871 LT NB1 Line, where "Sort No." then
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
    line_fields(engine, table, declared, &names).is_some_and(|fields| {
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
            if !(name.eq_ignore_ascii_case(want) && field.is_some() && facts(engine, object, c) == own) {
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
    let kinds = family.kinds.count();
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
    match (family.sorted, family.relation, layout) {
        (_, Relation::None, Layout::Single { set, validate, gap }) => {
            if kinds == 0 {
                alone_last(set, gap)
            } else {
                (family.sorted || kinds == 1 || kinds == 4) && alone_before_value(set, validate, gap)
            }
        }
        // The pair with an OnValidate of its own after the last control, on the page without a kind (1754, 1847 LT
        // NS7).
        (
            _,
            Relation::None,
            Layout::Pair {
                validate: true,
                first,
                second,
            },
        ) => kinds == 0 && first == last && second == last,
        // On the sorted pages the pair together in every slot (1847, 1872, 1923, 1968), split first and last (1872,
        // 1923).
        (true, Relation::None, Layout::Pair { first, second, .. }) => first == second || (first, second) == (0, last),
        (false, Relation::None, Layout::Pair { first, second, .. }) => match kinds {
            0 | 4 => pair_slots(first, second),
            1 => first == BEFORE_VALUE && second == BEFORE_VALUE,
            _ => false,
        },
        // The Remark pair beside a TableRelation on the page with its own kind: 1857 right before Value, 1871 LT NB5
        // and LT NB6 before Name, right after Value and after the last control.
        (
            false,
            Relation::Landing | Relation::Later,
            Layout::Single {
                set: EditableStyle,
                validate: false,
                gap,
            },
        ) => {
            family.kinds
                == Kinds {
                    page: true,
                    ..Kinds::default()
                }
                && [0, BEFORE_VALUE, AFTER_VALUE, last].contains(&gap)
        }
        _ => false,
    }
}
