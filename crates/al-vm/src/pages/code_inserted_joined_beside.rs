//! An action Visible that joins two comparisons (`joined_visible`) beside a fact its first cells left out (al-runner issue
//! 10169): ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (corpus pull request 1908, open)
//! measures it on the sorted page with every property kind (1853) beside one shape of each fact: the read-only control of
//! element 1 of an array of two Text[30] elements with the CaptionClass of the same element of a second such array (:691),
//! the cue-group Usage FactBox (:349), a FactBox enqueuing through a local procedure (:434, :483) and the three at once
//! (:511) (LT NW4, the pages :602-:2275), and on the six-condition relation page (1845) with each joined form on MarkLine
//! (LT NW5, :3090, :3245). BC 29.1 shows and saves the rows and answers MarkLine's Visible() No after each SetValue
//! (:2639-:2748, :3663-:3682), 3 runs of 3. `coded_joined_beside` names those pages; the page-with-code gate takes them
//! (`coded_extra_shape_as`), they run under `list-new-line-extra-code-coded-joined-visible-beside` from their open on, and
//! the joined action's Visible() read is let through after the landing and after the Value SetValue
//! (`joined_beside_visible_read`). Every other composition keeps the earlier behavior, main's refusal: another shape of
//! main's array, cue-group or indirect-enqueue entries beside the joined Visible (the neighbors of
//! tests/neighbors/10169-joined-beside), and the full combination of LT NW6 (:4160, :4545).

use super::code_inserted_coded::{RelationSixSlot, SORTED_WIDE_PAGE, SORTED_WIDE_RELATION, lit};
use super::pinned_shape::TestCall;
use super::state::{CodedObjects, FactboxStep};
use super::*;
use al_builtins::page_op::PageMethod;

/// A page of corpus pull request 1908 whose joined Visible the page-with-code steps take (`Session::coded_joined_beside`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum JoinedBeside {
    /// Beside the read-only control of `Kind[1]` (:691, `joined_beside_array_control`), the pages :602 and :841.
    Array,
    /// Beside the cue-group Usage FactBox :349 (`cue_marks_measured` with `joined_cue`), the pages :1080 and :1319.
    Cue,
    /// Beside the FactBox enqueuing through the local procedure StartCount :434 (:479, :483), the pages :1558 and :1797.
    Indirect,
    /// The three at once, the FactBox :511, the pages :2036 and :2275.
    Three,
    /// On the six-condition relation page of 1845, its first action the joined one (`RelationSixSlot::JoinedAction`), the
    /// pages :3090 and :3245.
    RelationSix,
}

impl Session {
    /// Which page of corpus pull request 1908 host `st` is, when it is one: one joined action (:732-:738), the page
    /// properties of `SORTED_WIDE_PAGE` whole and a SourceTableView sorting on one field (1853's sorted page), no FactBox with
    /// an OnPageBackgroundTaskError and no literal control, and by equality the one shape the cells measure of each fact
    /// beside it, alone or all three, with no TableRelation: the Kind control (`joined_beside_array_control`), the Usage part
    /// as the third FactBox (`cue_marks_measured` with `joined_cue`), the third FactBox enqueuing through a local procedure;
    /// or none of them, on the page of `sorted_relation_six_page` with the joined action first. Any other composition is
    /// `None` and keeps the earlier behavior: another shape of main's array, cue-group or indirect-enqueue entries (the
    /// neighbors NewLine_JoinedBesideAnElementOfAnArrayOfTextWithNoLength, ...TheCuePartOfTheCueGroupRepro and
    /// ...AFactBoxEnqueuingThroughAProcedureThatIsNotLocal), and LT NW6 (:4160 and :4545 join all four with literal controls).
    pub(super) fn coded_joined_beside(&self, st: &St) -> Result<Option<JoinedBeside>, Signal> {
        let engine = self.engine();
        if Self::coded_joined_actions(&engine, st).len() != 1
            || Self::coded_task_error_part(&engine, st)
            || Self::coded_literal_control_props(page_of(&engine, st))
        {
            return Ok(None);
        }
        let table = self.table(&self.page_rec(st))?;
        let base = engine
            .tables
            .get(table.object as usize)
            .and_then(Option::as_ref)
            .unwrap_or(&table);
        let object = st.borrow().object as usize;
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
        let page = page_of(&engine, st);
        let related = page.controls.iter().any(|c| c.prop("tablerelation").is_some());
        // Each fact beside the joined Visible: absent (`Some(false)`), in 1908's one shape (`Some(true)`), or in a shape of
        // main's entries 1908 does not measure (`None`, which keeps main's way).
        let measured = |present: bool, exact: bool| match (present, exact) {
            (false, _) => Some(false),
            (true, true) => Some(true),
            (true, false) => None,
        };
        let arrays: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| Self::coded_array_element_binding(&engine, object, c))
            .collect();
        let array = measured(
            !arrays.is_empty(),
            matches!(arrays.as_slice(), [c] if Self::joined_beside_array_control(&engine, object, c)),
        );
        let parts = st.borrow().parts.clone();
        let third = parts.last().map(|(_, part)| part);
        let cue = measured(
            Self::coded_cue_part(&engine, st),
            third.is_some_and(|part| {
                Self::cue_marks_measured(&engine, part.borrow().object as usize, page_of(&engine, part), true)
            }),
        );
        let enqueuers: Vec<(usize, usize, usize)> = parts
            .iter()
            .enumerate()
            .filter_map(|(i, (_, part))| {
                Self::coded_indirect_enqueue_procedure(&engine, part).map(|r| (i, part.borrow().object as usize, r))
            })
            .collect();
        // StartCount, a local procedure (:483, :571), called from the third part's OnAfterGetCurrRecord (:479, :567).
        let indirect = measured(
            !enqueuers.is_empty(),
            matches!(enqueuers.as_slice(), [(i, o, r)]
                if *i + 1 == parts.len() && engine.program.objects[*o].routines[*r].local),
        );
        let (Some(array), Some(cue), Some(indirect)) = (array, cue, indirect) else {
            return Ok(None);
        };
        let six = || {
            page.controls.iter().any(|c| {
                Self::later_relation_counts(&engine, c, &table) == Some(SORTED_WIDE_RELATION)
                    && Self::sorted_relation_six_page(&engine, object, page, &table, c, RelationSixSlot::JoinedAction)
            })
        };
        Ok(match (related, (array, cue, indirect)) {
            (false, (true, false, false)) => Some(JoinedBeside::Array),
            (false, (false, true, false)) => Some(JoinedBeside::Cue),
            (false, (false, false, true)) => Some(JoinedBeside::Indirect),
            (false, (true, true, true)) => Some(JoinedBeside::Three),
            (true, (false, false, false)) if six() => Some(JoinedBeside::RelationSix),
            _ => None,
        })
    }

    /// Whether field control `control` of page `object` is the Kind control of 1908 (:691): `Kind[1]` of an
    /// `array[2] of Text[30]` (:823) with CaptionClass `KindHeader[1]`, the same element of a second such array (:824;
    /// `coded_array_element` holds the CaptionClass to that), Editable = false, a ToolTip and ApplicationArea, and no
    /// trigger of its own. Main's other array shapes, an array of Text with no length among them, keep main's way beside the
    /// joined Visible (the neighbor NewLine_JoinedBesideAnElementOfAnArrayOfTextWithNoLength).
    fn joined_beside_array_control(engine: &crate::Engine, object: usize, control: &ir::Control) -> bool {
        let o = &engine.program.objects[object];
        let element = Self::coded_array_element(engine, object, control).is_some_and(|e| {
            e.index == 1
                && e.size == 2
                && matches!(o.globals.get(e.array).map(|s| &s.ty), Some(RtType::Array(_, el)) if **el == RtType::Text(Some(30)))
        });
        let mut names: Vec<&str> = control.props.iter().map(|(k, _)| k.as_str()).collect();
        names.sort_unstable();
        element
            && names == ["applicationarea", "captionclass", "editable", "tooltip"]
            && control.props.iter().all(|(k, v)| match k.as_str() {
                "captionclass" => true,
                "editable" => lit(v, "false"),
                _ => matches!(v, ir::PropVal::Lit(_)),
            })
            && control.triggers.iter().all(|(n, _)| n == "__sourceset")
    }

    /// Whether the test's `call` on control `control` of page `st` is a read of the joined action's Visible() on a page of
    /// `coded_joined_beside`, right after the landing or after the Value SetValue (`FactboxStep::Coded` with no or one
    /// SetValue since): the reads of :2639 and :2643 (each NW4 handler alike, to :2748) and of :3663, :3667, :3678 and :3682,
    /// which BC answers No. Another call, another control or another step keeps main's refusal (`refuse_off_factbox_row`,
    /// `coded_expressions_true`).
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
        Ok(at_step
            && Self::coded_joined_actions(&self.engine(), st) == [idx]
            && self.coded_joined_beside(st)?.is_some())
    }
}
