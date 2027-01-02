//! Whether the host's stored row, read for a part's `CurrPage.Update`, differs from the row the host read only in FlowFields
//! the page calculated: the store holds none, so the row did not change and the host is not read again. Entry:
//! [`Session::only_host_flowfields_differ`], asked by `host_after_part_update` (parts.rs). Served for the shape of assumption
//! `part-update-host-flowfield` (al-runner issue 13066); every other shape keeps the comparison of whole rows.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value_codec;
use al_ir::{CalcMethod, PageType};

impl Session {
    /// `read` is the host's row as its page read it, `stored` the row in the store. The probe's cells
    /// (corpus-pr3349:"PAG RU Tests"/TotalNotZero_PartUpdate_RowKept, TotalNotZero_ActionAfterUpdate_SameRow,
    /// TotalNotZero_PartUpdate_SecondRowKept): a Card the test opened for editing, which declares OnAfterGetRecord, one
    /// linked temporary ListPart, `CurrPage.Update()` on a stored part row, a FlowField that is an Integer sum on a control.
    pub(super) fn only_host_flowfields_differ(
        &mut self,
        st: &St,
        (host, c): (&St, usize),
        stored: &[Value],
        read: &[Value],
    ) -> Result<bool, Signal> {
        let hrec = self.page_rec(host);
        let table = self.table(&hrec)?;
        if stored.len() != read.len()
            || stored.len() != table.fields.len()
            || !self.flowfield_host_measured(st, host, c)
        {
            return Ok(false);
        }
        let differing: Vec<usize> = (0..stored.len())
            .filter(|&i| !value_codec::same_stored(&stored[i], &read[i]))
            .collect();
        if differing.is_empty() {
            return Ok(false);
        }
        if !differing
            .iter()
            .all(|&i| self.integer_sum_on_control(host, table.object as usize, i))
        {
            return Ok(false);
        }
        // A FlowField whose value moved since the host read it is not measured: calculate it again and compare.
        let now = Rc::new(RefCell::new(hrec.borrow().working_copy()));
        now.borrow_mut().fields = stored.to_vec().into();
        self.page_calc_fields(&now, &differing)?;
        let now = now.borrow().fields.to_vec();
        if !differing.iter().all(|&i| value_codec::same_stored(&now[i], &read[i])) {
            return Ok(false);
        }
        assume(Assumption::PartUpdateHostFlowfield);
        Ok(true)
    }

    /// The part `st` of the cells on a row that is not its first: it stays on that row, as a Card's linked list part over a
    /// stored table does (corpus-pr3349:"PAG RU Tests"/TotalZero_PartUpdate_SecondRowKept, TotalNotZero_PartUpdate_SecondRowKept).
    /// Asked by `part_keeps_later_row`.
    pub(super) fn flowfield_part_keeps_later_row(&mut self, st: &St) -> Result<bool, Signal> {
        let Some((host, c)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(false);
        };
        let table = self.table(&self.page_rec(&host))?.object as usize;
        let fields = self.engine.program.objects[table]
            .table
            .as_ref()
            .map_or(0, |t| t.fields.len());
        let measured = self.flowfield_host_measured(st, &host, c)
            && !st.borrow().typed_over_edit
            && (0..fields).any(|i| self.integer_sum_on_control(&host, table, i));
        if measured {
            assume(Assumption::PartUpdateHostFlowfield);
        }
        Ok(measured)
    }

    /// Field `pos` of the host's table is an Integer sum FlowField, not negated, that a control of the host shows.
    fn integer_sum_on_control(&self, host: &St, table: usize, pos: usize) -> bool {
        let engine = self.engine();
        let Some(field) = engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(pos))
        else {
            return false;
        };
        field.ty == RtType::Integer
            && field
                .calc
                .as_ref()
                .is_some_and(|calc| calc.method == CalcMethod::Sum && !calc.negate)
            && page_of(&engine, host)
                .controls
                .iter()
                .any(|control| matches!(control.binding, ir::Binding::Field(p) if p == pos))
    }

    /// The host, the part and the step of the cells.
    fn flowfield_host_measured(&self, st: &St, host: &St, c: usize) -> bool {
        let engine = self.engine();
        let host_page = page_of(&engine, host);
        let control = &host_page.controls[c];
        let (h, s) = (host.borrow(), st.borrow());
        self.page_type(host) == Some(&PageType::Card)
            && matches!(self.page_type(st), Some(PageType::Other(kind)) if kind == "listpart")
            && h.parts.len() == 1
            && control.part_link.as_ref().is_some_and(|link| {
                link.entries.len() == 1
                    && link.view.is_none()
                    && link.provider.is_none()
                    && link.consts.is_empty()
                    && link.not_blank.is_empty()
                    && matches!(link.entries[0], ir::LinkEntry::Field(..))
            })
            && control.prop("updatepropagation").is_none()
            && h.mode == PageMode::Edit
            && h.opened_by_test
            && !h.modal
            && !h.caught_by_trap
            && !h.dirty
            && s.saved_by_update
            && !s.draft
            && self.page_rec(st).borrow().temporary
            && self.declares(host, "onaftergetrecord")
            && !self.declares_or_ext_declares(host, "onaftergetcurrrecord")
            && !self.declares_or_ext_declares(st, "onaftergetrecord")
            && !self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            && self.unextended_unsubscribed(host)
            && self.unextended_unsubscribed(st)
    }
}
