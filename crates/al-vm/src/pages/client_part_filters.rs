//! A TestPage filter on a part is the client's: a host action whose code replaces the filters of the part's `Rec` and asks no
//! `CurrPage.Update` on the part leaves the test's filters on it (al-runner issue 11805, corpus PR 2796,
//! TestFilterAfterRecReset.al "LT FSR Test"/TPart_One_Reset_HostAction_ViewKept). Entry points:
//! `Session::hold_test_filtered_parts` (before the action's body) and `Session::restore_test_filtered_parts` (after it).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use std::cell::RefCell;
use std::rc::Rc;

/// The part whose `Rec` held exactly the test's filters when a host action started.
pub(super) struct HeldPart {
    part: St,
    filters: Vec<FieldFilter>,
    updates_asked: u32,
}

impl Session {
    /// The part of `st` whose group 0 filters are the test's, when `st` is a Card the test opened with OpenEdit and did not
    /// switch. Measured: its one part an unlinked ListPart without a row trigger, the test's filters matching a row. With no
    /// test filter, or with a filter page code added beside it, no cell says what BC does, and the part keeps what the action
    /// leaves. Where the action leaves `Rec` decides nothing: it is on a blanked record after Copy ("LT FSR Test"/
    /// TPart_One_Copy_HostAction_ViewKept).
    pub(super) fn hold_test_filtered_parts(&mut self, st: &St) -> Result<Vec<HeldPart>, Signal> {
        let engine = self.engine();
        let page_type = |object: u32| engine.object_facts[object as usize].page_type.clone();
        let (idx, part) = {
            let host = st.borrow();
            if !host.test_open_edit()
                || host.mode_switched_since_open
                || page_type(host.object) != Some(ir::PageType::Card)
            {
                return Ok(Vec::new());
            }
            match (&host.parts[..], host.hidden_parts.is_empty()) {
                ([(idx, part)], true) => (*idx, part.clone()),
                _ => return Ok(Vec::new()),
            }
        };
        let control = &page_of(&engine, st).controls[idx];
        if control
            .part_link
            .as_ref()
            .is_some_and(|l| !l.entries.is_empty() || l.view.is_some() || l.provider.is_some())
            || page_type(part.borrow().object) != Some(ir::PageType::Other("listpart".into()))
            || self.declares(&part, "onfindrecord")
            || self.declares(&part, "onnextrecord")
            || self.declares(&part, "onaftergetrecord")
            || self.declares(&part, "onaftergetcurrrecord")
        {
            return Ok(Vec::new());
        }
        let rec = self.page_rec(&part);
        let held = {
            let p = part.borrow();
            let r = rec.borrow();
            let filters: Vec<FieldFilter> = r.filters.iter().filter(|f| f.group == 0).cloned().collect();
            let typed = !p.test_filters.is_empty()
                && filters.len() == p.test_filters.len()
                && p.test_filters
                    .iter()
                    .all(|t| p.test_typed_filter(&r, t.field).is_some());
            typed.then(|| HeldPart {
                part: part.clone(),
                filters,
                updates_asked: p.updates_asked,
            })
        };
        let Some(held) = held else {
            return Ok(Vec::new());
        };
        // Every cell's filter shows a row.
        let copy = Rc::new(RefCell::new(rec.borrow().clone()));
        let used = self.ret_used;
        let rows = self.view_rows(&copy, 1);
        self.ret_used = used;
        Ok(if rows?.is_empty() { Vec::new() } else { vec![held] })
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
