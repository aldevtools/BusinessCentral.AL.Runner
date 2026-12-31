//! A Provider part's `CurrPage.Update` that its host's page-variable field asked for in its OnValidate: the part reads its
//! rows again, and the parts linked to it follow, also to no row (al-runner issue 12635). Entry points:
//! `reread_provider_after_update` (by `controls.rs` `control_set_value`), `stays_without_row_after_update`
//! (`end_move_no_read.rs`).
//!
//! Measured by corpus PR 3129 (objects/page/properties/provider/FpeProviderEmptyTests.Codeunit.al, the same on BC 27.5,
//! 28.5 and 29.0), assumption `provider-update-rereads-part`: the part asks OnFindRecord `=>`, and `=><` when that finds
//! nothing (`=><` alone when it stood on no row), reads its rows, and each linked part follows. `First()` on a part the
//! read left without a row answers No and runs nothing.

use super::*;

const ENTRY: al_builtins::assumptions::Assumption = al_builtins::assumptions::Assumption::ProviderUpdateRereadsPart;

impl Session {
    pub(super) fn reread_provider_after_update(
        &mut self,
        host: &St,
        control: usize,
        part_updates: &[(usize, bool)],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        // One `Update` of one part, with and without the save; more asks are not measured.
        let &[(part_control, _)] = part_updates else {
            return Ok(());
        };
        if host_refreshed || !self.host_of_measured_reread(host, control) {
            return Ok(());
        }
        let Some((_, part)) = self
            .shown_and_hidden_parts(host)
            .into_iter()
            .find(|(i, _)| *i == part_control)
        else {
            return Ok(());
        };
        // The refresh still waits: no other rule read the part (`refill_parts_after_host_validate`,
        // `read_parts_that_asked_update`).
        if !part.borrow().refresh.asked_by_update()
            || self.page_rec(&part).borrow().key != 0
            || !self.measured_reread_provider(host, part_control, &part)
        {
            return Ok(());
        }
        al_builtins::assumptions::assume(ENTRY);
        part.borrow_mut().refresh.cancel();
        self.read_provider_from_its_row(&part)?;
        let no_row = part.borrow().cursor == Cursor::None;
        part.borrow_mut().update_reread_no_row = no_row;
        self.find_first_after_no_row(host, part_control);
        self.sync_dependents(&part)
    }

    /// OnFindRecord `=>` from the row the part stands on, then `=><` when nothing is found (`=><` alone on no row), and the
    /// window from the row found. Rec keeps its position between the two finds (`set0` `L.find(=><)=false:10000`).
    fn read_provider_from_its_row(&mut self, part: &St) -> Result<(), Signal> {
        let stands = part.borrow().cursor == Cursor::Row;
        let found = (stands && self.nav_find(part, "=>")?) || self.nav_find(part, "=><")?;
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.window.from_start = false;
            p.stale = false;
            p.pending = None;
        }
        if !found {
            let rec = self.page_rec(part);
            let blank = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = blank;
            part.borrow_mut().cursor = Cursor::None;
            return Ok(());
        }
        self.read_rows_around_found(part, false)
    }

    /// The parts linked to `provider` that show no row for it find their first row with OnFindRecord(`-`) as they fill
    /// again (`set1` `B.find(-):0[10000]`).
    fn find_first_after_no_row(&self, host: &St, provider: usize) {
        let engine = self.engine();
        let page = page_of(&engine, host);
        for (i, part) in self.shown_and_hidden_parts(host) {
            let linked = page.controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider == Some(provider));
            let mut p = part.borrow_mut();
            if linked && p.cursor == Cursor::None && p.link_names_no_row {
                p.find_first_after_no_row = true;
            }
        }
    }

    /// A top-level Card or Document the test opened with OpenEdit, on a stored row it holds no edit of; the control is
    /// bound to a page variable.
    fn host_of_measured_reread(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let variable = matches!(page_of(&engine, host).controls[control].binding, ir::Binding::Var(_));
        let h = host.borrow();
        variable
            && matches!(
                engine.object_facts[h.object as usize].page_type,
                Some(ir::PageType::Card | ir::PageType::Document)
            )
            && h.host.is_none()
            && h.test_open_edit()
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.dirty
    }

    /// An unlinked ListPart that says `InsertAllowed = false` and not `Editable = false`, with no row trigger but
    /// OnFindRecord and OnNextRecord (both or neither), no extension and no subscriber, without an edit, that is the
    /// Provider of CardParts in the FactBoxes area only.
    fn measured_reread_provider(&self, host: &St, control: usize, part: &St) -> bool {
        let engine = self.engine();
        let host_page = page_of(&engine, host);
        let linked_card_parts = host_page
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| c.part_link.as_ref().is_some_and(|l| l.provider == Some(control)))
            .all(|(i, c)| {
                c.factbox
                    && self.shown_and_hidden_parts(host).iter().any(|(j, p)| {
                        *j == i && self.engine.object_facts[p.borrow().object as usize].page_type_lower() == "cardpart"
                    })
            });
        let unlinked = host_page.controls[control]
            .part_link
            .as_ref()
            .is_none_or(|l| l.entries.is_empty() && l.provider.is_none());
        let object = part.borrow().object as usize;
        let state = {
            let c = part.borrow();
            c.open && !c.draft && !c.dirty && c.parts.is_empty()
        };
        self.part_is_provider(host, control)
            && linked_card_parts
            && unlinked
            && state
            && self.engine.object_facts[object].page_type_lower() == "listpart"
            && self.page_property_is(part, "InsertAllowed", "false")
            && !self.says_editable_false(part)
            && self.page_rec(part).borrow().ascending
            && page_of(&engine, part).extensions.is_empty()
            && !engine.events.any_subscriber_of(object)
            && !self.declares(part, "onaftergetrecord")
            && !self.declares(part, "onaftergetcurrrecord")
            && self.declares(part, "onfindrecord") == self.declares(part, "onnextrecord")
    }

    /// Whether part `st` shows no row since the read of its `Update`.
    pub(super) fn stays_without_row_after_update(st: &St) -> bool {
        let s = st.borrow();
        s.update_reread_no_row && s.cursor == Cursor::None
    }
}
