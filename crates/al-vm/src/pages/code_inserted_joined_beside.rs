//! An action Visible that joins two comparisons (`joined_visible`) beside a fact its first cells left out (al-runner issue
//! 10169): ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (corpus pull request 1908, merged
//! at 497b2294a, not pinned yet) measures it on the sorted page with every property kind (1853) beside one shape of each fact: the read-only control of
//! element 1 of an array of two Text[30] elements with the CaptionClass of the same element of a second such array (:691),
//! the cue-group Usage FactBox (:349), a FactBox enqueuing through a local procedure (:434, :483) and the three at once
//! (:511) (LT NW4, the pages :602-:2275), and on the six-condition relation page (1845) with each joined form on MarkLine
//! (LT NW5, :3090, :3245). BC 29.1 shows and saves the rows and answers MarkLine's Visible() No after each SetValue
//! (:2639-:2748, :3663-:3682), 3 runs of 3. Its follow-up,
//! ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al (the corpus follow-up of pull request
//! 1908, corpus pull request 1935, merged at e577c0578, not pinned yet; LT NW9, the cells :2721-:2875 and :3128-:3142), moves one fact of an `and` page and of an `or` page
//! each, and BC 29.1 shows and saves the rows with the readings of 1908, 3 runs of 3: the Usage FactBox with no Visible
//! joined on the page (:38), ClearNote's Visible() read on 1908's Array And, Array Or and Cue And pages (:2909-:2943), the
//! third FactBox with the error trigger of ListNewLineExtraCodeCodedTaskError.al :165-:169 (:276, :333), the cuegroup part
//! of ListNewLineExtraCodeCodedCueGroupPart.al :197-:211 (:832), Kind and KindHeader of Text with no length (:1593,
//! :1832), StartCount not local (:1898), and a Caption on ClearNote of the relation page (:2502, :2657). `coded_joined_beside`
//! names those pages; the page-with-code gate takes them (`coded_extra_shape_as`), they run under
//! `list-new-line-extra-code-coded-joined-visible-beside` from their open on, and the joined action's Visible() read, and
//! on those three pages ClearNote's, is let through after the landing and after the Value SetValue
//! (`joined_beside_visible_read`). Every other composition keeps the earlier behavior, main's refusal: another shape of
//! main's array, cue-group, indirect-enqueue or task-error entries beside the joined Visible, two follow-up facts at once
//! and other array lengths or element types (the follow-up's "Not measured", :27-:31, and the neighbors of
//! tests/neighbors/10169-joined-beside), and the full combination of LT NW6 (:4160, :4545). A background task that fails
//! on those pages is refused when it fails (`Session::coded_extra_error`).

use super::code_inserted_coded::{RelationSixSlot, SORTED_WIDE_PAGE, SORTED_WIDE_RELATION, lit, text_global};
use super::pinned_shape::{TestCall, boolean_variable_prop};
use super::state::{CodedObjects, FactboxStep};
use super::*;
use al_builtins::page_op::PageMethod;

/// A page of corpus pull request 1908 or of its follow-up whose composition the page-with-code steps take
/// (`Session::coded_joined_beside`). The follow-up's lines are those of
/// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al (corpus pull request 1935, merged at e577c0578, not pinned yet).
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
    /// :2559.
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

/// The facts of `Session::joined_beside_facts`: the Kind control's element type, the cue part, whether the enqueuing
/// procedure is local, and whether the third FactBox has the error trigger.
type BesideFacts = (Option<ArrayText>, Option<JoinedCue>, Option<bool>, bool);

impl JoinedBeside {
    /// The cue part this page shows as its third FactBox, if any.
    pub(super) fn cue(self) -> Option<JoinedCue> {
        match self {
            JoinedBeside::Cue | JoinedBeside::Three | JoinedBeside::CueUnjoined => Some(JoinedCue::Usage),
            JoinedBeside::CueLayout => Some(JoinedCue::Layout),
            _ => None,
        }
    }

    /// The two action slots of `sorted_relation_six_page` on page `beside`: 1845's two plain actions on any other page.
    pub(super) fn relation_six_actions(beside: Option<JoinedBeside>) -> [RelationSixSlot; 2] {
        use RelationSixSlot::*;
        match beside {
            Some(JoinedBeside::RelationSix) => [JoinedAction, Action],
            Some(JoinedBeside::RelationSixCaptioned) => [JoinedAction, CaptionedAction],
            _ => [Action, Action],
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
    ///   `sorted_relation_six_page` with the joined action first;
    /// - the follow-up, each fact alone, on an `and` and an `or` page of 1908 each: the Usage part with no Visible joined (:38,
    ///   :2721); the Kind control beside a third FactBox with the error trigger of TaskError.al :165-:169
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
        use ArrayText::{Sized, Unsized};
        use JoinedBeside::*;
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        // The form of the one joined Visible, `Some(true)` for `and`; `None` with no Visible joined.
        let and = match Self::coded_joined_actions(&engine, st).as_slice() {
            [] => None,
            [a] => Some(Self::joined_with_and(&engine, object, &page.controls[*a])),
            _ => return Ok(None),
        };
        let plain_visible = page.controls.iter().all(|c| {
            c.kind != ir::ControlKind::Action
                || c.prop("visible").is_none()
                || boolean_variable_prop(&engine.program, object, c, "visible").is_some()
        });
        if Self::coded_literal_control_props(page)
            || (and.is_none() && !(plain_visible && Self::coded_cue_part(&engine, st)))
        {
            return Ok(None);
        }
        let table = self.table(&self.page_rec(st))?;
        let base = engine
            .tables
            .get(table.object as usize)
            .and_then(Option::as_ref)
            .unwrap_or(&table);
        let properties = &engine.program.objects[object].properties;
        let mut page_set: Vec<String> = properties
            .iter()
            .filter(|p| Self::coded_wide_page_property(p))
            .map(|(n, _)| n.to_ascii_lowercase())
            .collect();
        page_set.sort_unstable();
        let sorted = properties
            .iter()
            .any(|p| Self::coded_sorting_view_fields(p, base) == Some(1));
        if !(sorted && page_set == SORTED_WIDE_PAGE) {
            return Ok(None);
        }
        let related = page.controls.iter().any(|c| c.prop("tablerelation").is_some());
        let Some(facts) = Self::joined_beside_facts(&engine, st) else {
            return Ok(None);
        };
        let six = |beside: JoinedBeside| {
            page.controls.iter().any(|c| {
                Self::later_relation_counts(&engine, c, &table) == Some(SORTED_WIDE_RELATION)
                    && Self::sorted_relation_six_page(
                        &engine,
                        object,
                        page,
                        &table,
                        c,
                        JoinedBeside::relation_six_actions(Some(beside)),
                    )
            })
        };
        let usage = Some(JoinedCue::Usage);
        Ok(match (and, related, facts) {
            (Some(_), false, (Some(Sized), None, None, false)) => Some(Array),
            (Some(_), false, (None, cue, None, false)) if cue == usage => Some(Cue),
            (Some(_), false, (None, None, Some(true), false)) => Some(Indirect),
            (Some(_), false, (Some(Sized), cue, Some(true), false)) if cue == usage => Some(Three),
            (Some(_), true, (None, None, None, false)) if six(RelationSix) => Some(RelationSix),
            (None, false, (None, cue, None, false)) if cue == usage => Some(CueUnjoined),
            (Some(_), false, (Some(Sized), None, None, true)) => Some(ArrayTaskError),
            (Some(_), false, (None, Some(JoinedCue::Layout), None, false)) => Some(CueLayout),
            (Some(_), false, (Some(Unsized), None, None, false)) => Some(TextArray),
            (Some(_), false, (None, None, Some(false), false)) => Some(GlobalIndirect),
            (Some(_), true, (None, None, None, false)) if six(RelationSixCaptioned) => Some(RelationSixCaptioned),
            _ => None,
        })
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
                    .find(|cue| Self::cue_marks_measured(engine, part_object, part_page, Some(*cue)))
            }),
        )?;
        let enqueuers: Vec<(usize, usize, usize)> = parts
            .iter()
            .enumerate()
            .filter_map(|(i, (_, part))| {
                Self::coded_indirect_enqueue_procedure(engine, part).map(|r| (i, part.borrow().object as usize, r))
            })
            .collect();
        let indirect = measured(
            !enqueuers.is_empty(),
            match enqueuers.as_slice() {
                [(i, o, r)] if Some(*i) == last => Some(engine.program.objects[*o].routines[*r].local),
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
        Some((array, cue, indirect, task_error.is_some()))
    }

    /// Whether the joined Visible of action `control` of page `object` is the `and` form of `joined_visible`.
    fn joined_with_and(engine: &crate::Engine, object: usize, control: &ir::Control) -> bool {
        matches!(control.prop("visible"), Some(ir::PropVal::Routine(r))
            if matches!(Self::exit_expression(engine, object, *r), Some(ir::Expr::Binary(ir::BinOp::And, ..))))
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

    /// Whether the test's `call` on control `control` of page `st` is a read of the joined action's Visible() on a page of
    /// `coded_joined_beside`, right after the landing or after the Value SetValue (`FactboxStep::Coded` with no or one
    /// SetValue since): the reads of :2639 and :2643 (each NW4 handler alike, to :2748) and of :3663, :3667, :3678 and :3682,
    /// which BC answers No; and on 1908's Array And and Array Or pages (:602, :841, `JoinedBeside::Array`) and its Cue And
    /// page (:1080, `JoinedBeside::Cue` with the `and` form) the same reads of an action with no Visible property,
    /// ClearNote's of the follow-up's :2909, :2913, :2924, :2928, :2939 and :2943, which BC answers Yes. Another call,
    /// another control, another page (Cue Or, Indirect, Three and the follow-up's own pages) or another step keeps main's
    /// refusal (`refuse_off_factbox_row`, `coded_expressions_true`).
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
                let and = Self::joined_with_and(&engine, object, &page.controls[*a]);
                (beside == Some(JoinedBeside::Array) || (beside == Some(JoinedBeside::Cue) && and))
                    && page
                        .controls
                        .get(idx)
                        .is_some_and(|c| c.kind == ir::ControlKind::Action && c.prop("visible").is_none())
            }
            _ => false,
        })
    }
}
