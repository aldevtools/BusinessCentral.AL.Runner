//! An action Visible that joins two comparisons (`joined_visible`) beside a fact its first cells left out (al-runner
//! issue 10169): ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (corpus pull request
//! 1908, merged at 497b2294a, not pinned yet) measures it on the sorted page with every property kind (1853) beside one
//! shape of each fact: the read-only control of element 1 of an array of two Text[30] elements with the CaptionClass of
//! the same element of a second such array (:691), the cue-group Usage FactBox (:349), a FactBox enqueuing through a
//! local procedure (:434, :483) and the three at once (:511) (LT NW4, the pages :602-:2275), and on the six-condition
//! relation page (1845) with each joined form on MarkLine (LT NW5, :3090, :3245). BC 29.1 shows and saves the rows and
//! answers MarkLine's Visible() No after each SetValue (:2639-:2748, :3663-:3682), 3 runs of 3. Its follow-up,
//! ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al (the corpus follow-up of pull
//! request 1908, corpus pull request 1935, merged at e577c0578, not pinned yet; LT NW9, the cells :2721-:2875 and
//! :3128-:3142), moves one fact of an `and` page and of an `or` page each, and BC 29.1 shows and saves the rows with
//! the readings of 1908, 3 runs of 3: the Usage FactBox with no Visible joined on the page (:38), ClearNote's Visible()
//! read on 1908's Array And, Array Or and Cue And pages (:2909-:2943), the third FactBox with the error trigger of
//! ListNewLineExtraCodeCodedTaskError.al :165-:169 (:276, :333), the cuegroup part of
//! ListNewLineExtraCodeCodedCueGroupPart.al :197-:211 (:832), Kind and KindHeader of Text with no length (:1593,
//! :1832), StartCount not local (:1898), and a Caption on ClearNote of the relation page (:2502, :2657).
//! `coded_joined_beside` names those pages; the page-with-code gate takes them (`coded_extra_shape_as`), they run under
//! `list-new-line-extra-code-coded-joined-visible-beside` from their open on, and the joined action's Visible() read,
//! and on those three pages ClearNote's, is let through after the landing and after the Value SetValue
//! (`joined_beside_visible_read`). Every other composition keeps the earlier behavior, main's refusal: another shape of
//! main's array, cue-group, indirect-enqueue or task-error entries beside the joined Visible, two follow-up facts at
//! once and other array lengths or element types (the follow-up's "Not measured", :27-:31, and the neighbors of
//! tests/neighbors/10169-joined-beside; NeighborsJoinedBesideClaims.al runs main's plain cue part, the follow-up's cue
//! layout on the Three page, main's thirty-element array, ClearNote's Visible() read on the Cue Or page, the joined
//! action second on the relation page and the line's row in the related table of the captioned relation page, which BC
//! 29.1 shows and saves, 3 runs of 3), and the full combination of LT NW6
//! (:4160, :4545). A background task that fails on those pages is refused when it fails (`Session::coded_extra_error`).
//! On the captioned relation page the follow-up measures only the cells with no row in the related table (:3128, :3142),
//! so a later SetValue there while it holds a row is refused (`Session::refuse_captioned_relation_row`).

use super::code_inserted_coded::{
    CuePart, LaterRelation, cue_prop_names, field_validates, global_type, lit, text_field, text_global,
};
use super::code_inserted_joined_visible::JoinedForm;
use super::hidden_part_journal_code::boolean_variable_prop;
use super::pinned_shape::TestCall;
use super::state::{CodedObjects, FactboxStep};
use super::*;
use al_builtins::page_op::PageMethod;

/// A page of corpus pull request 1908 or of its follow-up whose composition the page-with-code steps take
/// (`Session::coded_joined_beside`). The follow-up's lines are those of
/// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al (corpus pull request 1935,
/// merged at e577c0578, not pinned yet).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum JoinedBeside {
    /// Beside the read-only control of `Kind[1]` (:691, `joined_beside_array_control`), the pages :602 and :841.
    Array,
    /// Beside the cue-group Usage FactBox :349 (`JoinedCue::Usage`), the pages :1080 and :1319.
    Cue,
    /// Beside the FactBox enqueuing through the local procedure StartCount :434 (:479, :483), the pages :1558 and :1797.
    Indirect,
    /// The three at once, the FactBox :511, the pages :2036 and :2275.
    Three,
    /// On the six-condition relation page of 1845, its first action the joined one (`RelationSixSlot::JoinedAction`), the
    /// pages :3090 and :3245.
    RelationSix,
    /// The follow-up's Usage FactBox of 1908 (`JoinedCue::Usage`) on a page with no Visible joined, :38.
    CueUnjoined,
    /// The follow-up's pages beside `Kind[1]` whose third FactBox has the error trigger of TaskError.al :165-:169
    /// (`joined_beside_task_error`), :276, :354 and :592.
    ArrayTaskError,
    /// The follow-up's pages beside the cuegroup part of CueGroupPart.al :197-:211 (`JoinedCue::Layout`), :832, :895 and
    /// :1133.
    CueLayout,
    /// The follow-up's pages beside `Kind[1]` of arrays of Text with no length (`ArrayText::Unsized`), :1372 and :1611.
    TextArray,
    /// The follow-up's pages beside the FactBox enqueuing through StartCount not local, :1849, :1898, :1927 and :2165.
    GlobalIndirect,
    /// The follow-up's pages of `RelationSix` with a Caption on ClearNote (`RelationSixSlot::CaptionedAction`), :2404 and
    /// :2559, measured only while the related table holds no row (`refuse_captioned_relation_row`).
    RelationSixCaptioned,
}

/// The cue part of a page of `JoinedBeside` (`Session::cue_marks_measured`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum JoinedCue {
    /// 1908's Usage part :349, beside the joined Visible (`Cue`, `Three`) or with no Visible joined (`CueUnjoined`).
    Usage,
    /// The follow-up's part :832, the layout of CueGroupPart.al :197-:211 (`CueLayout`).
    Layout,
}

/// The element type of the arrays of the Kind control (`Session::joined_beside_array_control`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum ArrayText {
    /// Text[30], 1908's :823-:824.
    Sized,
    /// Text with no length, the follow-up's :1593-:1594 and :1832-:1833.
    Unsized,
}

/// Where the third FactBox's enqueuing procedure is declared (`Session::joined_beside_facts`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Enqueue {
    /// A local procedure, 1908's StartCount :483 and :571.
    Local,
    /// A procedure that is not local, the follow-up's :1898.
    Global,
}

/// The facts beside the joined Visible on a page (`Session::joined_beside_facts`), each `None` (`false`) when absent.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
struct BesideFacts {
    /// The element type of the arrays of the Kind control.
    array: Option<ArrayText>,
    /// The cue part shown as the third FactBox.
    cue: Option<JoinedCue>,
    /// The third FactBox's procedure that enqueues its task.
    enqueue: Option<Enqueue>,
    /// Whether the third FactBox has the error trigger of `joined_beside_task_error`.
    task_error: bool,
}

/// No fact beside the joined Visible.
const NO_FACTS: BesideFacts = BesideFacts {
    array: None,
    cue: None,
    enqueue: None,
    task_error: false,
};

/// A page of `JoinedBeside` off the relation page (`BESIDE_PAGES`).
#[derive(Clone, Copy)]
struct BesidePage {
    /// Whether one action's Visible is joined.
    joined: bool,
    /// The facts beside it.
    facts: BesideFacts,
    beside: JoinedBeside,
}

/// The pages of `JoinedBeside` off the relation page.
const BESIDE_PAGES: [BesidePage; 9] = {
    use JoinedBeside::*;
    const ARRAY: BesideFacts = BesideFacts {
        array: Some(ArrayText::Sized),
        ..NO_FACTS
    };
    const CUE: BesideFacts = BesideFacts {
        cue: Some(JoinedCue::Usage),
        ..NO_FACTS
    };
    const INDIRECT: BesideFacts = BesideFacts {
        enqueue: Some(Enqueue::Local),
        ..NO_FACTS
    };
    const THREE: BesideFacts = BesideFacts {
        cue: CUE.cue,
        enqueue: INDIRECT.enqueue,
        ..ARRAY
    };
    const TASK_ERROR: BesideFacts = BesideFacts {
        task_error: true,
        ..ARRAY
    };
    const LAYOUT: BesideFacts = BesideFacts {
        cue: Some(JoinedCue::Layout),
        ..NO_FACTS
    };
    const UNSIZED: BesideFacts = BesideFacts {
        array: Some(ArrayText::Unsized),
        ..NO_FACTS
    };
    const GLOBAL: BesideFacts = BesideFacts {
        enqueue: Some(Enqueue::Global),
        ..NO_FACTS
    };
    const fn joined(facts: BesideFacts, beside: JoinedBeside) -> BesidePage {
        BesidePage {
            joined: true,
            facts,
            beside,
        }
    }
    [
        joined(ARRAY, Array),
        joined(CUE, Cue),
        joined(INDIRECT, Indirect),
        joined(THREE, Three),
        BesidePage {
            joined: false,
            facts: CUE,
            beside: CueUnjoined,
        },
        joined(TASK_ERROR, ArrayTaskError),
        joined(LAYOUT, CueLayout),
        joined(UNSIZED, TextArray),
        joined(GLOBAL, GlobalIndirect),
    ]
};

/// A control of the six-condition relation page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (corpus
/// pull request 1845, merged at 1361918c, not pinned yet, :296-:434), the page 1908's LT NW5 pages and the follow-up's
/// relation pages copy with the joined action (`Session::relation_six_page`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum RelationSixSlot {
    Repeater,
    /// A field bound to a Text field of Rec without an OnValidate of its own, with no property but ApplicationArea.
    Field,
    /// A field bound to a Text field of Rec, with no property but ApplicationArea and an OnValidate, in the slot of the
    /// landing control (Name, :314).
    CodedField,
    /// The later control, its Editable a Boolean variable of the page (:331).
    Later,
    /// A field bound to an unbounded Text variable of the page, with ApplicationArea and Editable = false and no trigger.
    ReadOnlyVariable,
    Part,
    /// An action with ApplicationArea and an OnAction only.
    Action,
    /// An action with ApplicationArea, a Visible that joins two comparisons (`joined_visible`) and an OnAction only: MarkLine
    /// of 1908's relation pages :3174-:3177 and :3329-:3332, in the slot of the first action.
    JoinedAction,
    /// An action with ApplicationArea, a Caption and an OnAction only: ClearNote of the follow-up's :2499-:2502 and
    /// :2654-:2657, in the slot of the second action (`JoinedBeside::RelationSixCaptioned`).
    CaptionedAction,
}

/// The controls of 1845's page in their order (:312-:399): the repeater, Name (with code), Note, Mark, Value (the later
/// control), Shown, Status, Checked, Kind, the three FactBoxes and the two actions, whose slots
/// `JoinedBeside::relation_six_actions` fills from `RELATION_SIX_FIRST_ACTION` on.
const RELATION_SIX_PAGE: [RelationSixSlot; 14] = {
    use RelationSixSlot::*;
    [
        Repeater,
        CodedField,
        Field,
        Field,
        Later,
        Field,
        Field,
        Field,
        ReadOnlyVariable,
        Part,
        Part,
        Part,
        Action,
        Action,
    ]
};

/// The slot of the first of the two actions in `RELATION_SIX_PAGE`, the second after it.
const RELATION_SIX_FIRST_ACTION: usize = 12;

/// A control of a FactBox of 1845's page (`Session::relation_six_parts`), each with ApplicationArea only and no trigger but
/// an action's OnAction.
#[derive(Clone, Copy, PartialEq, Eq)]
enum RelationSixPartSlot {
    /// A field bound to a Text field of Rec.
    Field,
    /// A field bound to an unbounded Text variable of the part.
    Variable,
    /// An action with an OnAction.
    Action,
}

/// The controls of the three FactBoxes of 1845's page (:178-:274): on page Info the fields Note and Mark and the variable
/// Info (:199); on page Picture the field Value and an action; on page Usage the variable Usage (:273).
const RELATION_SIX_PARTS: [&[RelationSixPartSlot]; 3] = {
    use RelationSixPartSlot::*;
    [&[Field, Field, Variable], &[Field, Action], &[Variable]]
};

impl JoinedBeside {
    /// The cue part this page shows as its third FactBox, if any.
    pub(super) fn cue(self) -> Option<JoinedCue> {
        match self {
            JoinedBeside::Cue | JoinedBeside::Three | JoinedBeside::CueUnjoined => Some(JoinedCue::Usage),
            JoinedBeside::CueLayout => Some(JoinedCue::Layout),
            _ => None,
        }
    }

    /// The two action slots of `relation_six_page` on the relation page `self`: the joined action first, then 1845's plain
    /// action, or the follow-up's captioned one.
    fn relation_six_actions(self) -> [RelationSixSlot; 2] {
        use RelationSixSlot::*;
        match self {
            JoinedBeside::RelationSixCaptioned => [JoinedAction, CaptionedAction],
            _ => [JoinedAction, Action],
        }
    }

    /// Whether 1908's page `self` is measured with the joined Visible true too (`refuse_joined_visible_true`): its LT NW4 and
    /// LT NW5 pages, copied with the true forms in
    /// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedTrue.al (LT NV4 :39-:1712, LT NV5 :2250, :2405).
    /// The follow-up's pages are measured false only.
    pub(super) fn true_measured(self) -> bool {
        use JoinedBeside::*;
        matches!(self, Array | Cue | Indirect | Three | RelationSix)
    }
}

impl Session {
    /// Which page of corpus pull request 1908 or of its follow-up host `st` is, when it is one. Each has the page properties
    /// of `SORTED_WIDE_PAGE` whole and a SourceTableView sorting on one field (1853's sorted page), no literal control, and
    /// one action whose Visible joins two comparisons (:732-:738), or, on the follow-up's :38 only, none and no Visible on an
    /// action but a Boolean variable (Suggest's, :205). Beside it, by equality, one measured shape of each fact
    /// (`joined_beside_facts`), with no TableRelation but on the relation page, with either form of the joined Visible:
    /// - 1908: the Kind control (`ArrayText::Sized`), the Usage part as the third FactBox (`JoinedCue::Usage`) or the third
    ///   FactBox enqueuing through a local procedure, alone or all three; or none of them, on the page of
    ///   `relation_six_page` with the joined action first;
    /// - the follow-up, each fact alone, on an `and` and an `or` page of 1908 each: the Usage part with no Visible joined
    ///   (:38, :2721); the Kind control beside a third FactBox with the error trigger of TaskError.al :165-:169
    ///   (`joined_beside_task_error`, :354, :592, :2777, :2791), the cuegroup part of CueGroupPart.al :197-:211
    ///   (`JoinedCue::Layout`, :895, :1133, :2805, :2819), the Kind control over arrays of Text with no length
    ///   (`ArrayText::Unsized`, :1372, :1611, :2833, :2847), the third FactBox enqueuing through a procedure that is not local
    ///   (:1927, :2165, :2861, :2875), and the relation page with a Caption on ClearNote (`RelationSixSlot::CaptionedAction`,
    ///   :2404, :2559, :3128, :3142).
    ///
    /// Any other composition is `None` and keeps the earlier behavior: another shape of main's array, cue-group,
    /// indirect-enqueue or task-error entries, a follow-up fact beside another one or on 1908's Three pages (the follow-up's
    /// "Not measured", :27-:31), and LT NW6 (:4160 and :4545 join all four with literal controls).
    pub(super) fn coded_joined_beside(&self, st: &St) -> Result<Option<JoinedBeside>, Signal> {
        use JoinedBeside::{RelationSix, RelationSixCaptioned};
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        // Whether one action has a joined Visible; two or more are no measured shape.
        let joined = match Self::coded_joined_actions(&engine, st).as_slice() {
            [] => false,
            [_] => true,
            _ => return Ok(None),
        };
        let plain_visible = page.controls.iter().all(|c| {
            c.kind != ir::ControlKind::Action
                || c.prop("visible").is_none()
                || boolean_variable_prop(&engine.program, object, c, "visible").is_some()
        });
        if Self::coded_literal_control_props(page) || (!joined && !(plain_visible && Self::coded_cue_part(&engine, st)))
        {
            return Ok(None);
        }
        let table = self.table(&self.page_rec(st))?;
        let base = Self::declared_table(&engine, &table);
        if !Self::coded_sorted_wide_page(&engine.program.objects[object].properties, base) {
            return Ok(None);
        }
        let related = page.controls.iter().any(|c| c.prop("tablerelation").is_some());
        let Some(facts) = Self::joined_beside_facts(&engine, st) else {
            return Ok(None);
        };
        let six = |beside: JoinedBeside| {
            page.controls.iter().any(|c| {
                Self::relation_six_count(&engine, c, &table)
                    && Self::relation_six_page(&engine, object, page, &table, c, beside.relation_six_actions())
            }) && Self::relation_six_parts(&engine, st, &table)
        };
        if related {
            return Ok((joined && facts == NO_FACTS)
                .then(|| [RelationSix, RelationSixCaptioned].into_iter().find(|b| six(*b)))
                .flatten());
        }
        Ok(BESIDE_PAGES
            .iter()
            .find(|p| p.joined == joined && p.facts == facts)
            .map(|p| p.beside))
    }

    /// The facts beside the joined Visible on host `st`, each absent (`None`, `false`) or in a measured shape: the
    /// element type of the Kind control (`joined_beside_array_control`), the cue part as the third FactBox
    /// (`cue_marks_measured`), whether the third FactBox enqueues through a local procedure (StartCount, 1908's :483 and
    /// :571 called from :479 and :567; the follow-up's :1898 not local), and whether the third FactBox alone has the error
    /// trigger of `joined_beside_task_error`. `None` when a fact is in a shape of main's entries none of these measures,
    /// which keeps main's way.
    fn joined_beside_facts(engine: &crate::Engine, st: &St) -> Option<BesideFacts> {
        fn measured<T>(present: bool, shape: Option<T>) -> Option<Option<T>> {
            match (present, shape) {
                (false, _) => Some(None),
                (true, Some(s)) => Some(Some(s)),
                (true, None) => None,
            }
        }
        let object = st.borrow().object as usize;
        let page = page_of(engine, st);
        let arrays: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| Self::coded_array_element_binding(engine, object, c))
            .collect();
        let array = measured(
            !arrays.is_empty(),
            match arrays.as_slice() {
                [c] => Self::joined_beside_array_control(engine, object, c),
                _ => None,
            },
        )?;
        let parts = st.borrow().parts.clone();
        let last = parts.len().checked_sub(1);
        let cue = measured(
            Self::coded_cue_part(engine, st),
            parts.last().and_then(|(_, part)| {
                let (part_object, part_page) = (part.borrow().object as usize, page_of(engine, part));
                [JoinedCue::Usage, JoinedCue::Layout]
                    .into_iter()
                    .find(|cue| Self::joined_cue_measured(engine, part_object, part_page, *cue))
            }),
        )?;
        let enqueuers: Vec<(usize, usize, usize)> = parts
            .iter()
            .enumerate()
            .filter_map(|(i, (_, part))| {
                Self::coded_indirect_enqueue_procedure(engine, part).map(|r| (i, part.borrow().object as usize, r))
            })
            .collect();
        let enqueue = measured(
            !enqueuers.is_empty(),
            match enqueuers.as_slice() {
                [(i, o, r)] if Some(*i) == last => Some(if engine.program.objects[*o].routines[*r].local {
                    Enqueue::Local
                } else {
                    Enqueue::Global
                }),
                _ => None,
            },
        )?;
        let erring: Vec<usize> = parts
            .iter()
            .enumerate()
            .filter(|(_, (_, part))| {
                page_of(engine, part)
                    .triggers
                    .iter()
                    .any(|(n, _)| n == "onpagebackgroundtaskerror")
            })
            .map(|(i, _)| i)
            .collect();
        let task_error = measured(
            !erring.is_empty(),
            match erring.as_slice() {
                [i] if Some(*i) == last => Self::joined_beside_task_error(engine, &parts[*i].1).then_some(()),
                _ => None,
            },
        )?;
        Some(BesideFacts {
            array,
            cue,
            enqueue,
            task_error: task_error.is_some(),
        })
    }

    /// Whether cue part page `page` (object `object`) is the cue part `cue`, by equality. Beside the joined Visible of
    /// 1908 (`JoinedBeside::Cue` and `Three`, `JoinedCue::Usage`) only its Usage part (:349, :511), and that part nowhere
    /// else: the Text control Usage outside the cuegroup with Caption, ToolTip, a StyleExpr naming a Text variable and an
    /// OnDrillDown (:363), then the captioned cuegroup Counts (:375) holding the drill-down Hits (:378) of the captioned
    /// cuegroup cell of ListNewLineExtraCodeCodedCueGroupPart.al :1038, and Total over a field of a temporary record with
    /// Caption, ToolTip and the same StyleExpr (:389). The follow-up measures that part on the page with no Visible on an
    /// action (`JoinedBeside::CueUnjoined`, :38, :2721), and beside either joined form the part of
    /// ListNewLineExtraCodeCodedCueGroupPart.al :197-:211 (`JoinedCue::Layout`, :832-:849, :2805, :2819): the Usage control
    /// over a Text variable with ApplicationArea alone, then a cuegroup with no property holding the drill-down Hits alone.
    /// Beside the joined Visible another cue part of main's arms (`cue_marks_measured`) keeps main's way (the neighbor
    /// NewLine_PlainCueGroupPartBesideActionVisibleJoinedWithAnd, the plain Hits of CueGroupPart.al :1010).
    pub(super) fn joined_cue_measured(engine: &crate::Engine, object: usize, page: &ir::Page, cue: JoinedCue) -> bool {
        let part = CuePart::new(engine, object, page);
        let described = |c: &ir::Control| {
            cue_prop_names(c) == ["applicationarea", "caption", "styleexpr", "tooltip"]
                && c.props.iter().all(|(k, v)| match (k.as_str(), v) {
                    ("styleexpr", ir::PropVal::Lit(t)) => global_type(part.globals(), t) == Some(&RtType::Text(None)),
                    (_, v) => matches!(v, ir::PropVal::Lit(_)),
                })
        };
        let text =
            |c: &ir::Control| matches!(c.binding, ir::Binding::Var(g) if text_global(&engine.program, object, g));
        let usage = |c: &ir::Control| text(c) && described(c) && CuePart::drills(c);
        let total = |c: &ir::Control| {
            part.temp_integer(c) && described(c) && c.triggers.iter().all(|(n, _)| n == "__sourceset")
        };
        let field = |c: &ir::Control| c.kind == ir::ControlKind::Field;
        match cue {
            JoinedCue::Usage => matches!(page.controls.as_slice(), [u, g, h, t]
                if field(u) && !part.in_cue(u) && usage(u)
                    && g.kind == ir::ControlKind::CueGroup && part.captioned(1)
                    && field(h) && h.parent == Some(1) && part.drill(h)
                    && field(t) && t.parent == Some(1) && total(t)),
            JoinedCue::Layout => matches!(page.controls.as_slice(), [u, g, h]
                if field(u) && !part.in_cue(u) && text(u) && cue_prop_names(u) == ["applicationarea"] && u.triggers.is_empty()
                    && g.kind == ir::ControlKind::CueGroup && g.props.is_empty()
                    && field(h) && h.parent == Some(1) && part.drill(h)),
        }
    }

    /// Whether the TableRelation of later control `control` over table `table` has the 3 `field` and 3 `const` conditions
    /// of 1845's Value (ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al :334), each in the role
    /// `later_relation_exact` checks. Main takes every measured count on the sorted page with the page properties; beside
    /// the joined Visible only this one is measured.
    fn relation_six_count(engine: &crate::Engine, control: &ir::Control, table: &al_data::TableDef) -> bool {
        Self::later_relation_exact(engine, control, table) == Some(LaterRelation::OtherCount)
            && super::relation_lookup::control_relation_target(engine, control).is_some_and(|(_, _, conditions)| {
                let links = conditions.iter().filter(|c| c.1 == "field").count();
                (links, conditions.len() - links) == (3, 3)
            })
    }

    /// Refuses the later SetValue into control `idx` of host `st` on the relation page with a Caption on ClearNote
    /// (`JoinedBeside::RelationSixCaptioned`) while the related table holds a row. The follow-up measures there only the
    /// cells with no row (:3128, :3142, the cells of 1908 :3408 and :3533) and names the other relation cells beside a
    /// captioned ClearNote as not measured (:31). BC 29.1 shows and saves the row with the line's choice row too (the
    /// neighbor NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowOfTheLineAndCaptionedOtherAction, 3 runs
    /// of 3), but no cell measures it.
    pub(super) fn refuse_captioned_relation_row(&self, st: &St, idx: usize) -> Result<(), Signal> {
        if self.coded_joined_beside(st)? != Some(JoinedBeside::RelationSixCaptioned) {
            return Ok(());
        }
        let related = {
            let engine = self.engine();
            page_of(&engine, st)
                .controls
                .get(idx)
                .and_then(|c| super::relation_lookup::control_relation_target(&engine, c))
                .map(|(def, ..)| def)
        };
        if related.is_none_or(|def| self.store.stored_rows(&self.cx, &def).is_empty()) {
            return Ok(());
        }
        st.borrow_mut().forget_code_inserted_line();
        unsupported(
            "a SetValue into the related control of the relation page with a Caption on its other action, beside the \
             joined Visible, while the related table holds a row (not measured)",
        )
    }

    /// Whether page `page` of object `object`, over table `table`, has the controls of 1845's page slot by slot
    /// (`RELATION_SIX_PAGE`), with the later control `later` in the Value slot and the two actions in `actions`' slots.
    /// 1897 measures the relation alone in 36 other page shapes, which main takes (`sorted_with_page_props` in
    /// `coded_extra_shape_as`); beside the joined Visible only 1845's shape is measured, so each other shape keeps the
    /// refusal of a joined Visible beside a TableRelation. The clauses are those main held 1845's page to before 1897
    /// (review of al-runner PR 10037, 2026-12-03): the slots' order and count, ApplicationArea on every control but the
    /// repeater, no property on the repeater, no property but ApplicationArea on a field of Rec, a Text field of Rec without
    /// an OnValidate of its own but in the landing's slot, the variable's slot an unbounded Text variable with no trigger
    /// and no property but ApplicationArea and Editable = false, the later control's Editable a Boolean variable, and each
    /// action as its slot has it.
    fn relation_six_page(
        engine: &crate::Engine,
        object: usize,
        page: &ir::Page,
        table: &al_data::TableDef,
        later: &ir::Control,
        actions: [RelationSixSlot; 2],
    ) -> bool {
        use RelationSixSlot::*;
        let program = &engine.program;
        let slot = |c: &ir::Control| {
            if c.kind != ir::ControlKind::Repeater && c.prop("applicationarea").is_none() {
                return None;
            }
            if std::ptr::eq(c, later) {
                return boolean_variable_prop(program, object, c, "editable").map(|_| Later);
            }
            let only = |names: &[&str]| {
                c.props
                    .iter()
                    .all(|(k, v)| names.contains(&k.as_str()) && Self::plain_prop(k, v))
            };
            let triggers: Vec<&str> = c.triggers.iter().map(|(n, _)| n.as_str()).collect();
            let field =
                matches!(c.binding, ir::Binding::Field(f) if text_field(table, f)) && only(&["applicationarea"]);
            let plain_field =
                field && !matches!(c.binding, ir::Binding::Field(f) if field_validates(program, table, f));
            let variable = matches!(c.binding, ir::Binding::Var(g) if text_global(program, object, g));
            match (&c.kind, triggers.as_slice()) {
                (ir::ControlKind::Repeater, []) if c.props.is_empty() => Some(Repeater),
                (ir::ControlKind::Field, []) if plain_field => Some(Field),
                (ir::ControlKind::Field, ["onvalidate"]) if field => Some(CodedField),
                (ir::ControlKind::Field, [])
                    if variable && only(&["applicationarea", "editable"]) && c.prop("editable").is_some() =>
                {
                    Some(ReadOnlyVariable)
                }
                (ir::ControlKind::Part, []) => Some(Part),
                (ir::ControlKind::Action, ["onaction"]) if only(&["applicationarea"]) => Some(Action),
                (ir::ControlKind::Action, ["onaction"])
                    if c.prop("caption").is_some() && only(&["applicationarea", "caption"]) =>
                {
                    Some(CaptionedAction)
                }
                (ir::ControlKind::Action, ["onaction"])
                    if c.prop("visible").is_some()
                        && c.props.iter().all(|(k, v)| match k.as_str() {
                            "visible" => Self::joined_visible(engine, object, v),
                            _ => k == "applicationarea" && Self::plain_prop(k, v),
                        }) =>
                {
                    Some(JoinedAction)
                }
                _ => None,
            }
        };
        let mut want = RELATION_SIX_PAGE;
        want[RELATION_SIX_FIRST_ACTION..].copy_from_slice(&actions);
        page.controls.iter().map(slot).eq(want.into_iter().map(Some))
    }

    /// Whether the parts of host `st`, over table `table`, are 1845's FactBoxes slot by slot (`RELATION_SIX_PARTS`): each
    /// part control with no property but ApplicationArea and its SubPageLink, each part page with no property but PageType
    /// and SourceTable. The rest of the parts (their triggers, the enqueue, the link on the key) is `coded_extra_parts`'s,
    /// and `joined_beside_facts` keeps the error trigger, the cue part and the enqueue through a procedure off these pages.
    /// Main takes 1897's other part shapes beside the relation; beside the joined Visible they keep the refusal, as the page
    /// shapes of `relation_six_page` do.
    fn relation_six_parts(engine: &crate::Engine, st: &St, table: &al_data::TableDef) -> bool {
        let host = page_of(engine, st);
        let parts = st.borrow().parts.clone();
        parts.len() == RELATION_SIX_PARTS.len()
            && parts.iter().zip(RELATION_SIX_PARTS).all(|((idx, part), slots)| {
                let control_plain = host.controls[*idx]
                    .props
                    .iter()
                    .all(|(k, v)| matches!(k.as_str(), "applicationarea" | "subpagelink") && Self::plain_prop(k, v));
                let part_object = part.borrow().object as usize;
                let properties = engine.program.objects[part_object]
                    .properties
                    .iter()
                    .all(|p| matches!(p.0.to_ascii_lowercase().as_str(), "pagetype" | "sourcetable"));
                let slot = |c: &ir::Control| {
                    use RelationSixPartSlot::*;
                    let plain = c.prop("applicationarea").is_some()
                        && c.props
                            .iter()
                            .all(|(k, v)| k == "applicationarea" && Self::plain_prop(k, v));
                    let triggers: Vec<&str> = c.triggers.iter().map(|(n, _)| n.as_str()).collect();
                    match (&c.kind, &c.binding, triggers.as_slice()) {
                        _ if !plain => None,
                        (ir::ControlKind::Field, ir::Binding::Field(f), []) if text_field(table, *f) => Some(Field),
                        (ir::ControlKind::Field, ir::Binding::Var(g), [])
                            if text_global(&engine.program, part_object, *g) =>
                        {
                            Some(Variable)
                        }
                        (ir::ControlKind::Action, _, ["onaction"]) => Some(Action),
                        _ => None,
                    }
                };
                control_plain
                    && properties
                    && page_of(engine, part)
                        .controls
                        .iter()
                        .map(slot)
                        .eq(slots.iter().copied().map(Some))
            })
    }

    /// Whether the OnPageBackgroundTaskError trigger of part `part` is the follow-up's :333-:337, line for line
    /// ListNewLineExtraCodeCodedTaskError.al :165-:169: its five parameters, IsHandled the only `var`, and the body
    /// `Usage := 'Failed'; IsHandled := true;` over the Text variable a control of the part shows.
    fn joined_beside_task_error(engine: &crate::Engine, part: &St) -> bool {
        let object = part.borrow().object as usize;
        let page = page_of(engine, part);
        let Some(routine) = page
            .triggers
            .iter()
            .find(|(n, _)| n == "onpagebackgroundtaskerror")
            .and_then(|(_, r)| engine.program.objects[object].routines.get(*r))
        else {
            return false;
        };
        let shown = |g: usize| {
            text_global(&engine.program, object, g)
                && page
                    .controls
                    .iter()
                    .any(|c| matches!(c.binding, ir::Binding::Var(v) if v == g))
        };
        let body: Vec<&ir::Stmt> = routine
            .body
            .stmts()
            .iter()
            .filter(|s| !matches!(s, ir::Stmt::Pos(_)))
            .collect();
        routine.params == 5
            && routine.by_var == [false, false, false, false, true]
            && matches!(body.as_slice(), [ir::Stmt::Assign(ir::Place::Global(g), usage), ir::Stmt::Assign(ir::Place::Local(4), handled)]
                if shown(*g)
                    && matches!(usage.unconverted(), ir::Expr::Const(ir::Const::Text(t)) if t == "Failed")
                    && matches!(handled.unconverted(), ir::Expr::Const(ir::Const::Boolean(true))))
    }

    /// The element type of the arrays of field control `control` of page `object` when it is the Kind control of 1908 (:691):
    /// `Kind[1]` of an `array[2] of Text[30]` (:823) with CaptionClass `KindHeader[1]`, the same element of a second such
    /// array (:824; `coded_array_element` holds the CaptionClass to that), Editable = false, a ToolTip and ApplicationArea,
    /// and that control over two arrays of Text with no length (the follow-up's :1593-:1594, :1832-:1833).
    /// Main's other array shapes keep main's way beside the joined Visible.
    fn joined_beside_array_control(engine: &crate::Engine, object: usize, control: &ir::Control) -> Option<ArrayText> {
        let o = &engine.program.objects[object];
        let element = Self::coded_array_element(engine, object, control)
            .filter(|e| e.index == 1 && e.size == 2)
            .and_then(|e| match o.globals.get(e.array).map(|s| &s.ty) {
                Some(RtType::Array(_, el)) if **el == RtType::Text(Some(30)) => Some(ArrayText::Sized),
                Some(RtType::Array(_, el)) if **el == RtType::Text(None) => Some(ArrayText::Unsized),
                _ => None,
            });
        let mut names: Vec<&str> = control.props.iter().map(|(k, _)| k.as_str()).collect();
        names.sort_unstable();
        let shaped = names == ["applicationarea", "captionclass", "editable", "tooltip"]
            && control.props.iter().all(|(k, v)| match k.as_str() {
                "captionclass" => true,
                "editable" => lit(v, "false"),
                _ => matches!(v, ir::PropVal::Lit(_)),
            })
            && control.triggers.iter().all(|(n, _)| n == "__sourceset");
        element.filter(|_| shaped)
    }

    /// Whether the test's `call` on control `control` of page `st` is a read of the joined action's Visible() on a page
    /// of `coded_joined_beside`, right after the landing or after the Value SetValue (`FactboxStep::Coded` with no or
    /// one SetValue since): the reads of :2639 and :2643 (each NW4 handler alike, to :2748) and of :3663, :3667, :3678
    /// and :3682, which BC answers No; and on 1908's Array And and Array Or pages (:602, :841, `JoinedBeside::Array`)
    /// and its Cue And page (:1080, `JoinedBeside::Cue` with the `and` form) the same reads of an action with no
    /// Visible property, ClearNote's of the follow-up's :2909, :2913, :2924, :2928, :2939 and :2943, which BC answers
    /// Yes, only while the joined Visible was false at the test's last call (`PageState::coded_joined_visible`; a
    /// change at this call is refused after, `refuse_joined_visible_true`): the follow-up's pages have 1908's false
    /// forms, and the true forms of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedTrue.al read no
    /// other action (the neighbor NewLine_OtherActionVisibleReadBesideActionVisibleJoinedTrueWithAnd, which BC reads
    /// Yes, 3 runs of 3). Another call, another control, another page (Cue Or, the neighbor
    /// NewLine_OtherActionVisibleReadOnCuePageBesideActionVisibleJoinedWithOr; Indirect, Three and the follow-up's own
    /// pages) or another step keeps main's refusal (`refuse_off_factbox_row`, `coded_expressions_true`).
    pub(super) fn joined_beside_visible_read(
        &self,
        st: &St,
        call: Option<TestCall>,
        control: Option<usize>,
    ) -> Result<bool, Signal> {
        let (Some(TestCall::Other(PageMethod::Visible)), Some(idx)) = (call, control) else {
            return Ok(false);
        };
        let at_step = {
            let s = st.borrow();
            s.host.is_none()
                && s.coded_objects == CodedObjects::Extra
                && matches!(
                    s.code_inserted_row.as_ref().map(|r| r.factbox),
                    Some(FactboxStep::Coded { steps: 0 | 1 })
                )
        };
        if !at_step {
            return Ok(false);
        }
        let beside = self.coded_joined_beside(st)?;
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        Ok(match Self::coded_joined_actions(&engine, st).as_slice() {
            [a] if *a == idx => beside.is_some(),
            [a] => {
                let and = page.controls[*a]
                    .prop("visible")
                    .and_then(|v| Self::joined_form(&engine, object, v))
                    .is_some_and(|f| matches!(f, JoinedForm::And));
                Self::joined_visible_was_false(st)
                    && (beside == Some(JoinedBeside::Array) || (beside == Some(JoinedBeside::Cue) && and))
                    && page
                        .controls
                        .get(idx)
                        .is_some_and(|c| c.kind == ir::ControlKind::Action && c.prop("visible").is_none())
            }
            _ => false,
        })
    }
}
