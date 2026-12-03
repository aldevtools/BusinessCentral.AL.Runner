//! An action Visible that joins two comparisons (`joined_visible`) beside a fact its first cells left out (al-runner issue
//! 10169): ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (corpus pull request 1908, open)
//! measures it on the sorted page with every property kind (1853) beside an array-element control, a cue-group FactBox, a
//! FactBox enqueuing through a procedure and the three at once (LT NW4, :602-:2275), and on the six-condition relation page
//! (1845) with each joined form on MarkLine (LT NW5, :3090, :3245). BC 29.1 shows and saves the rows and answers MarkLine's
//! Visible() No after each SetValue (:2639-:2748, :3663-:3682), 3 runs of 3. `coded_joined_beside` names those pages; the
//! page-with-code gate takes them (`coded_extra_shape_as`), they run under
//! `list-new-line-extra-code-coded-joined-visible-beside` from their open on, and the joined action's Visible() read is let
//! through after the landing and after the Value SetValue (`joined_beside_visible_read`). Every other composition keeps
//! main's way, the full combination of LT NW6 (:4160, :4545) among them.

use super::code_inserted_coded::{RelationSixSlot, SORTED_WIDE_PAGE, SORTED_WIDE_RELATION};
use super::pinned_shape::TestCall;
use super::state::{CodedObjects, FactboxStep};
use super::*;
use al_builtins::page_op::PageMethod;

/// A page of corpus pull request 1908 whose joined Visible the page-with-code steps take (`Session::coded_joined_beside`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum JoinedBeside {
    /// Beside the read-only control of `Kind[1]` (:691), the pages :602 and :841.
    Array,
    /// Beside the cue-group FactBox :349 (`cue_marks_measured`), the pages :1080 and :1319.
    Cue,
    /// Beside the FactBox enqueuing through a procedure :434 (:479), the pages :1558 and :1797.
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
    /// an OnPageBackgroundTaskError and no literal control, and by equality one of the facts beside it the cells measure,
    /// alone or all three, with no TableRelation; or none of them, on the page of `sorted_relation_six_page` with the joined
    /// action first. Any other composition is `None` (LT NW6 :4160 and :4545 join all four with literal controls; the
    /// neighbors of tests/neighbors/10169-joined-beside).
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
        let beside = (
            Self::coded_array_element_page(&engine, st),
            Self::coded_cue_part(&engine, st),
            Self::coded_indirect_enqueue_page(&engine, st),
        );
        let six = || {
            page.controls.iter().any(|c| {
                Self::later_relation_counts(&engine, c, &table) == Some(SORTED_WIDE_RELATION)
                    && Self::sorted_relation_six_page(&engine, object, page, &table, c, RelationSixSlot::JoinedAction)
            })
        };
        Ok(match (related, beside) {
            (false, (true, false, false)) => Some(JoinedBeside::Array),
            (false, (false, true, false)) => Some(JoinedBeside::Cue),
            (false, (false, false, true)) => Some(JoinedBeside::Indirect),
            (false, (true, true, true)) => Some(JoinedBeside::Three),
            (true, (false, false, false)) if six() => Some(JoinedBeside::RelationSix),
            _ => None,
        })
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
