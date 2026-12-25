//! A TestPage filter on a part is the client's: a host action whose code replaces the filters of the part's `Rec` and asks no
//! `CurrPage.Update` on the part leaves the test's filters on it (al-runner issue 11805, corpus PR 2796,
//! TestFilterAfterRecReset.al "LT FSR Test"/TPart_One_Reset_HostAction_ViewKept). Entry points:
//! `Session::hold_test_filtered_parts` (before the action's body) and `Session::restore_test_filtered_parts` (after it).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;

/// A part whose `Rec` held exactly the test's filters when a host action started.
pub(super) struct HeldPart {
    part: St,
    filters: Vec<FieldFilter>,
    updates_asked: u32,
}

impl Session {
    /// The parts of `st` whose group 0 filters are the test's, when `st` is a Card the test opened with OpenEdit (or
    /// OpenView) and did not switch. Measured for an unlinked ListPart only; with no test filter, or with a filter page code
    /// added beside it, no cell says what BC does, and the part keeps what the action leaves.
    pub(super) fn hold_test_filtered_parts(&self, st: &St) -> Vec<HeldPart> {
        let host = st.borrow();
        if !(host.test_open_edit() || host.test_open_view()) || host.mode_switched_since_open {
            return Vec::new();
        }
        let engine = self.engine();
        let page_type = |object: u32| engine.object_facts[object as usize].page_type.clone();
        // OpenView is measured only on a host without a source table over a temporary part (corpus PR 2776,
        // NoSrcHostPartViewBlankLine.al "LT NSPR Test"/ValueFilter_BuildQuiet_FilterStillApplies).
        let view = host.test_open_view();
        if page_type(host.object) != Some(ir::PageType::Card) || (view && self.has_source(st)) {
            return Vec::new();
        }
        let controls = &page_of(&engine, st).controls;
        let mut held = Vec::new();
        for (idx, part) in &host.parts {
            let p = part.borrow();
            if page_type(p.object) != Some(ir::PageType::Other("listpart".into()))
                || controls[*idx]
                    .part_link
                    .as_ref()
                    .is_some_and(|l| !l.entries.is_empty() || l.view.is_some() || l.provider.is_some())
                || p.test_filters.is_empty()
            {
                continue;
            }
            let rec = self.page_rec(part);
            let r = rec.borrow();
            if view && !r.temporary {
                continue;
            }
            let filters: Vec<FieldFilter> = r.filters.iter().filter(|f| f.group == 0).cloned().collect();
            if filters.len() == p.test_filters.len()
                && p.test_filters
                    .iter()
                    .all(|t| p.test_typed_filter(&r, t.field).is_some())
            {
                held.push(HeldPart {
                    part: part.clone(),
                    filters,
                    updates_asked: p.updates_asked,
                });
            }
        }
        held
    }

    /// Puts the test's filters back on each held part whose code asked no Update: every group 0 filter the action left goes,
    /// also one on another field ("LT FSR Test"/TPart_Range_SetRangeQty_HostAction_ViewKept). The host's own Update changes
    /// nothing here (TPart_One_Reset_HostAction_HostUpdateTrue_ViewKept).
    pub(super) fn restore_test_filtered_parts(&self, held: Vec<HeldPart>) {
        for h in held {
            if h.part.borrow().updates_asked != h.updates_asked {
                continue;
            }
            let rec = self.page_rec(&h.part);
            let mut r = rec.borrow_mut();
            let left = r.filters.iter().filter(|f| f.group == 0);
            if left.clone().count() == h.filters.len()
                && left
                    .zip(&h.filters)
                    .all(|(a, b)| a.field == b.field && crate::records::same_expr(&a.expr, &b.expr))
            {
                continue;
            }
            assume(Assumption::HostActionPartTestFilter);
            r.filters.retain(|f| f.group != 0);
            r.filters.extend(h.filters);
        }
    }
}
