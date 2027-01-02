//! Whether the host's stored row, read for a part's `CurrPage.Update`, is the row the host read apart from the FlowFields the
//! page calculated: the store holds none, so the row did not change, the host is not read again and the part stays on its
//! row. Entry: [`Session::host_unchanged_but_flowfields`], asked by `host_after_part_update` (parts.rs). Served for the shape
//! of assumption `part-update-host-flowfield` (al-runner issue 13066); every other shape keeps the comparison of whole rows.

use super::*;
use al_builtins::value_codec;
use al_ir::{CalcMethod, PageType};

impl Session {
    /// `read` is the host's row as its page read it, `stored` the row in the store. True in the shape of the probes
    /// (corpus-pr3349:"PAG RU Tests", corpus-pr3356:"PAG RV Tests") when the row differs at most in FlowFields whose values
    /// are still the ones the host read.
    pub(super) fn host_unchanged_but_flowfields(
        &mut self,
        st: &St,
        (host, c): (&St, usize),
        stored: &[Value],
        read: &[Value],
    ) -> Result<bool, Signal> {
        let hrec = self.page_rec(host);
        let table = self.table(&hrec)?;
        if stored.len() != read.len() || stored.len() != table.fields.len() || !self.flowfield_shape(st, host, c)? {
            return Ok(false);
        }
        let Some(shown) = self.shown_integer_sums(host, table.object as usize) else {
            return Ok(false);
        };
        let same_elsewhere = (0..stored.len())
            .filter(|i| !shown.contains(i))
            .all(|i| value_codec::same_stored(&stored[i], &read[i]));
        if !same_elsewhere {
            return Ok(false);
        }
        // A FlowField whose value moved since the host read it is not measured: calculate it again and compare.
        let now = Rc::new(RefCell::new(hrec.borrow().working_copy()));
        now.borrow_mut().fields = stored.to_vec().into();
        self.gate_read(|s| s.page_calc_fields(&now, &shown))?;
        let now = now.borrow().fields.to_vec();
        Ok(shown.iter().all(|&i| value_codec::same_stored(&now[i], &read[i])))
    }

    /// The FlowFields of the host's table that its controls show, when there is one and every one is an Integer sum, not
    /// negated.
    fn shown_integer_sums(&self, host: &St, table: usize) -> Option<Vec<usize>> {
        let engine = self.engine();
        let schema = engine.program.objects[table].table.as_ref()?;
        let mut shown = Vec::new();
        for control in &page_of(&engine, host).controls {
            let ir::Binding::Field(pos) = control.binding else {
                continue;
            };
            let field = schema.fields.get(pos)?;
            let Some(calc) = field.calc.as_ref() else { continue };
            if field.ty != RtType::Integer || calc.method != CalcMethod::Sum || calc.negate {
                return None;
            }
            shown.push(pos);
        }
        (!shown.is_empty()).then_some(shown)
    }

    /// The host, the part, the step and the part's view of the cells.
    fn flowfield_shape(&mut self, st: &St, host: &St, c: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let host_page = page_of(&engine, host);
        let control = &host_page.controls[c];
        let pages = {
            let (h, s) = (host.borrow(), st.borrow());
            host_page.controls.iter().filter(|c| c.part_page.is_some()).count() == 1
                && h.parts.len() == 1
                && h.test_open_edit()
                && !h.mode_switched_since_open
                && !h.caught_by_trap
                && !h.dirty
                && s.saved_by_update
                && !s.draft
                && !s.typed_over_edit
        };
        let link = control.part_link.as_ref().is_some_and(|link| {
            link.entries.len() == 1
                && link.view.is_none()
                && link.provider.is_none()
                && link.consts.is_empty()
                && link.not_blank.is_empty()
                && matches!(link.entries[0], ir::LinkEntry::Field(..))
        });
        let host_code = matches!(host_page.triggers.as_slice(), [(name, _)] if name == "onaftergetrecord")
            && page_of(&engine, st).triggers.is_empty()
            && self.unextended_unsubscribed(host)
            && self.unextended_unsubscribed(st);
        let prec = self.page_rec(st);
        if !(pages
            && link
            && host_code
            && control.prop("updatepropagation").is_none()
            && self.page_type(host) == Some(&PageType::Card)
            && matches!(self.page_type(st), Some(PageType::Other(kind)) if kind == "listpart")
            && self.is_list(st)
            && prec.borrow().temporary)
        {
            return Ok(false);
        }
        // The part stands on a row of its view, and the view fits one load (`part_keeps_later_row` refuses otherwise).
        let rows = self.gate_read(|s| s.view_rows(&prec, load_size() + 1))?;
        let held = self.row_key(&prec)?;
        let table = self.table(&prec)?;
        Ok(!exceeds_a_load(rows.len()) && rows.iter().any(|r| Self::same_key(&table.primary_key(r), &held)))
    }
}
