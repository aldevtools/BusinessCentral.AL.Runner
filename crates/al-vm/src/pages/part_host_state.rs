//! What the host's state says about `Editable()` and `Enabled()` of a field of a part, whatever the part control's own
//! properties say (al-runner issues 10734, 10737 and 10744, combined into 10745). Entry: `part_host_says_no`, which
//! `part_field_gate` asks first, and `part_reads_as_edit`, which it asks last.
//!
//! BC's rules, the same on BC 27.5, 28.5 and 29.0 (assumption part-field-under-host-state, until the corpus pins the probes):
//! - **A group of the host** around the part control whose Editable is false, a literal or an expression evaluated at the
//!   read, makes `Editable()` of every field of the part read No: a field of the record, a page variable, a field whose own
//!   Editable is true, through a group that says true inside or around it, behind a part control that says Editable = true.
//!   Its Enabled does the same for `Enabled()`. Neither changes the other read, nor `Enabled()` of an action of the part
//!   (PartUnderGroupNeighbours.al, every test, corpus PR 2207; PartUnderGroupState.al `Editable = Flag`, corpus PR 2163).
//! - **A CardPart that shows no row** reads `Editable()` No for every field bound to its record, also one whose own
//!   Editable is true or a true expression; a page variable reads its own answer (CardPartNoRowNeighbours.al
//!   Card_RowWithoutLines `Base NYNYNNY`, corpus PR 2206; CardPartNoRowEditable.al, corpus PR 2169).
//! - **A host without a source table that the test opened with OpenView**, also one whose OnOpenPage calls
//!   `CurrPage.Editable(false)`, shows its parts' fields as with the parts opened for edit: `Editable()` reads the field's
//!   own answer in edit mode (PartFieldOpenViewNeighbours.al Card_OpenView `Lines YYNYYN`, CardLocked_OpenView, corpus PR
//!   2205; PartFieldOpenViewHostShapes.al, corpus PR 2153). The part opens in view mode still: only the read changes. Such a
//!   host whose page says `Editable = false` makes every field of its parts read `Editable()` No, a page variable too
//!   (CardEdFalse_OpenView `Lines NYNNNN`).
//!
//! The cells measure them on a Card (with and without a source table), a Document and a ListPlus that has not switched its
//! mode since it opened, opened by the test's OpenEdit, OpenView or OpenNew, or by Run of a trapped Page variable, alone
//! (Card_PageRun) or after SetRecord; with a ListPart or a CardPart outside the FactBoxes area, unlinked or linked, on a row or not, a part a page
//! extension adds among them. A host that `CurrPage.Editable(false)` locked or whose page says `Editable = false` is measured
//! only by the OpenView rules (CardLocked_OpenView, CardEdFalse_OpenView). No cell calls `CurrPage.Editable(..)` on the
//! host after it opened, or on the part page. Every other host,
//! route, part or area keeps the earlier answer: a FactBox part reads every field No on BC (CardPartNoRowNeighbours.al
//! `FactBox NYNNNNN`), which the runner does not serve.

use super::page_run_close::PageRunCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether the host's state makes `Editable()` (`editable` true) or `Enabled()` of field `read` of part `st` read No:
    /// a group of the host that says false for the property the read asks, or (Editable() only) a CardPart on no row.
    pub(super) fn part_host_says_no(&mut self, st: &St, read: usize, editable: bool) -> Result<bool, Signal> {
        if page_of(&self.engine(), st).controls[read].kind != ir::ControlKind::Field {
            return Ok(false);
        }
        if editable && self.sourceless_view_says_editable_false(st) {
            assume(Assumption::PartFieldUnderHostState);
            return Ok(true);
        }
        let Some((host, idx)) = self.measured_host_part(st, false) else {
            return Ok(false);
        };
        let engine = self.engine();
        let record_field = matches!(page_of(&engine, st).controls[read].binding, ir::Binding::Field(_));
        let mut at = page_of(&engine, &host).controls[idx].parent;
        drop(engine);
        let asked = if editable { "editable" } else { "enabled" };
        while let Some(p) = at {
            let engine = self.engine();
            let group = page_of(&engine, &host).controls[p].kind == ir::ControlKind::Group;
            at = page_of(&engine, &host).controls[p].parent;
            drop(engine);
            if group && !self.prop_bool_now(&host, p, asked, true)? {
                assume(Assumption::PartFieldUnderHostState);
                return Ok(true);
            }
        }
        let part_type = self.engine().object_facts[st.borrow().object as usize].page_type_lower() == "cardpart";
        if editable && part_type && record_field && st.borrow().cursor == Cursor::None {
            assume(Assumption::PartFieldUnderHostState);
            return Ok(true);
        }
        Ok(false)
    }

    /// `Editable()` of field `read` of part `st` on a host without a source table that the test opened with OpenView: the
    /// field's own answer with the part in edit mode. `None` elsewhere.
    pub(super) fn part_reads_as_edit(&mut self, st: &St, read: usize) -> Result<Option<bool>, Signal> {
        if !self.part_reads_as_edit_applies(st, read) || self.read_only_expression_control(st, read) {
            return Ok(None);
        }
        assume(Assumption::PartFieldUnderHostState);
        let mode = std::mem::replace(&mut st.borrow_mut().mode, PageMode::Edit);
        let answer = self.control_editable(st, read);
        st.borrow_mut().mode = mode;
        answer.map(Some)
    }

    /// Whether part `st` shows on a host without a source table that the test opened with OpenView and whose page says
    /// `Editable = false`: every field of the part reads Editable() No, a page variable too (CardEdFalse_OpenView `Lines NYNNNN`).
    fn sourceless_view_says_editable_false(&self, st: &St) -> bool {
        self.measured_host_part(st, true).is_some_and(|(host, _)| {
            !self.has_source(&host) && host.borrow().test_open_view() && self.says_editable_false(&host)
        })
    }

    /// Whether `part_reads_as_edit` answers for field `read` of part `st` (see the module header).
    pub(super) fn part_reads_as_edit_applies(&self, st: &St, read: usize) -> bool {
        let Some((host, _)) = self.measured_host_part(st, true) else {
            return false;
        };
        !self.has_source(&host)
            && host.borrow().test_open_view()
            && !self.says_editable_false(&host)
            && page_of(&self.engine(), st).controls[read].kind == ir::ControlKind::Field
    }

    /// The host of part `st` and the index of its part control, when the cells measure them (see the module header). A host
    /// that `CurrPage.Editable(false)` locked in its OnOpenPage counts only where `locked_measured`.
    fn measured_host_part(&self, st: &St, locked_measured: bool) -> Option<(St, usize)> {
        let (host, idx) = st.borrow().host.clone()?;
        let host = host.upgrade()?;
        let engine = self.engine();
        if page_of(&engine, &host).controls[idx].factbox {
            return None;
        }
        let host_type = engine.object_facts[host.borrow().object as usize].page_type_lower();
        let part_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        if !matches!(host_type, "card" | "document" | "listplus") || !matches!(part_type, "listpart" | "cardpart") {
            return None;
        }
        drop(engine);
        let h = host.borrow();
        let route = h.test_open_edit()
            || h.test_open_view()
            || h.test_open_new()
            || (h.caught_by_trap
                && !h.modal
                && matches!(
                    h.trapped_run,
                    Some(PageRunCall::VariableAfterSetRecord | PageRunCall::VariableRunOnly)
                ));
        let locked = h.editable_off && !locked_measured;
        // No cell calls `CurrPage.Editable(..)` on the host after it opened (an action or a validate), nor on the part
        // page at all: those keep the earlier answer.
        let part = st.borrow();
        let set_by_code = h.editable_set_after_open || part.editable_off || part.editable_set_after_open;
        drop(part);
        let measured = h.still_as_opened() && route && !locked && !set_by_code;
        drop(h);
        (measured && (locked_measured || !self.says_editable_false(&host))).then_some((host, idx))
    }
}
