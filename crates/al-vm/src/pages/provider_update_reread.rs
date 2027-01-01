//! A Provider part's `CurrPage.Update` that its host's page-variable field asked for in its OnValidate: the part reads its
//! rows again, and the parts linked to it follow, also to no row (al-runner issue 12635). Entry points:
//! `reread_provider_after_update` (by `controls.rs` `control_set_value`), `stays_without_row_after_update`
//! (`end_move_no_read.rs`).
//!
//! Measured by corpus PRs 3129 and 3158 (objects/page/properties/provider/FpeProviderEmptyTests.Codeunit.al, the same on BC 27.5,
//! 28.5 and 29.0), assumption `provider-update-rereads-part`: the part asks OnFindRecord `=>`, and `=><` when that finds
//! nothing (`=><` alone when it stood on no row), reads its rows, and each linked part follows. `First()` on a part the
//! read left without a row answers No and runs nothing.

use super::*;

const ENTRY: al_builtins::assumptions::Assumption = al_builtins::assumptions::Assumption::ProviderUpdateRereadsPart;

/// The part is measured holding none to four rows.
const MEASURED_ROWS: i32 = 4;

impl Session {
    pub(super) fn reread_provider_after_update(
        &mut self,
        host: &St,
        control: usize,
        part_updates: &[(usize, bool)],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        // One `Update` of one part, with and without the save; more asks are not measured.
        if part_updates.is_empty() && !host_refreshed {
            return self.show_row_inserted_without_update(host);
        }
        let &[(part_control, save)] = part_updates else {
            return Ok(());
        };
        if host_refreshed || !self.host_of_measured_reread(host, control) {
            return Ok(());
        }
        // A part its Visible expression hides is not measured.
        let Some(part) = Self::shown_part(host, part_control) else {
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
        let rows = self.view_row_count(&part)?;
        if rows > MEASURED_ROWS
            || (rows == 0 && part.borrow().cursor == Cursor::None)
            || (rows > 0 && !self.measured_reread_with_rows(host, &part, save, rows)?)
        {
            return Ok(());
        }
        al_builtins::assumptions::assume(ENTRY);
        part.borrow_mut().refresh.cancel();
        self.read_provider_from_its_row(&part)?;
        let no_row = part.borrow().cursor == Cursor::None;
        part.borrow_mut().update_reread_no_row = no_row;
        if !no_row {
            self.find_first_after_no_row(host, part_control);
        }
        let synced = self.sync_dependents(&part);
        // It is for this sync only: a part the sync did not read keeps the usual find.
        for (_, linked) in self.shown_and_hidden_parts(host) {
            linked.borrow_mut().find_first_after_no_row = false;
        }
        synced
    }

    /// Where a part with rows in its view is measured. One row, standing on it: every served shape. More than one row
    /// (first row, or any of three): only `Update(false)` on a Card host over a temporary part with OnFindRecord. Rows
    /// coming back: one row, on any part an earlier reread left without one (a chain of the two measured steps;
    /// corpus-pr3129:"FPE Provider Empty Tests"/UpdateFalse_ProviderGetsItsRowsBack_FactBoxGroupShows, without
    /// OnFindRecord corpus-pr3183:"FPE Provider Empty Tests"/NoUpdate_ProviderFilterRemoved_FirstAnswersNo).
    fn measured_reread_with_rows(&mut self, host: &St, part: &St, save: bool, rows: i32) -> Result<bool, Signal> {
        let rec = self.page_rec(part);
        let stands = part.borrow().cursor == Cursor::Row;
        if stands {
            let key = self.row_key(&rec)?;
            let table = self.table(&rec)?;
            let places = if rows == 3 { 3 } else { 1 };
            let view = self.view_rows(&rec, places)?;
            if !view
                .iter()
                .any(|fields| Self::same_key(&table.primary_key(fields), &key))
            {
                return Ok(false);
            }
            if rows == 1 {
                return Ok(true);
            }
        } else {
            return Ok(rows == 1 && part.borrow().update_reread_no_row);
        }
        let card = self.engine.object_facts[host.borrow().object as usize].page_type == Some(ir::PageType::Card);
        Ok(!save && card && rec.borrow().temporary && self.declares(part, "onfindrecord"))
    }

    fn shown_part(host: &St, control: usize) -> Option<St> {
        host.borrow()
            .parts
            .iter()
            .find(|(i, _)| *i == control)
            .map(|(_, part)| part.clone())
    }

    /// A temporary part without OnFindRecord on a Card host that a reread left without a row, whose Rec the host's
    /// trigger put on the one row of its view (an Insert): it shows that row and the FactBox follows, without an `Update`
    /// (corpus-pr3183:"FPE Provider Empty Tests"/NoUpdate_ProviderRowsInserted_FirstAnswersYes).
    fn show_row_inserted_without_update(&mut self, host: &St) -> Result<(), Signal> {
        if self.engine.object_facts[host.borrow().object as usize].page_type != Some(ir::PageType::Card) {
            return Ok(());
        }
        for (control, part) in self.shown_and_hidden_parts(host) {
            if Self::shown_part(host, control).is_none()
                || !part.borrow().update_reread_no_row
                || part.borrow().cursor != Cursor::None
                || !self.page_rec(&part).borrow().temporary
                || self.declares(&part, "onfindrecord")
                || !self.rec_on_the_only_row(&part)?
            {
                continue;
            }
            al_builtins::assumptions::assume(ENTRY);
            self.read_rows_around_found(&part, false)?;
            self.find_first_after_no_row(host, control);
            let synced = self.sync_dependents(&part);
            for (_, linked) in self.shown_and_hidden_parts(host) {
                linked.borrow_mut().find_first_after_no_row = false;
            }
            synced?;
        }
        Ok(())
    }

    fn rec_on_the_only_row(&mut self, part: &St) -> Result<bool, Signal> {
        if self.view_row_count(part)? != 1 {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        let table = self.table(&rec)?;
        let key = self.row_key(&rec)?;
        let view = self.view_rows(&rec, 1)?;
        Ok(view
            .iter()
            .any(|fields| Self::same_key(&table.primary_key(fields), &key)))
    }

    /// Whether the part's Rec, blank since the reread, is on a row again.
    fn rec_holds_a_row(&mut self, part: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(part);
        let table = self.table(&rec)?;
        let blank = self.initial_fields(rec.borrow().table as usize);
        let holds = !Self::same_key(&self.row_key(&rec)?, &table.primary_key(&blank));
        Ok(holds && self.view_row_count(part)? > 0)
    }

    /// OnFindRecord `=>` from the row the part stands on, then `=><` when nothing is found (`=><` alone on no row), and the
    /// window from the row found. Rec keeps its position between the two finds (`set0` `L.find(=><)=false:10000`).
    fn read_provider_from_its_row(&mut self, part: &St) -> Result<(), Signal> {
        let stands = part.borrow().cursor == Cursor::Row;
        let mut found = stands && self.nav_find(part, "=>")?;
        if !found {
            // With several rows the second find starts on the last row of the view (
            // corpus-pr3183:"FPE Provider Empty Tests"/UpdateFalse_TwoRowProviderHidesAll_FactBoxFollows
            // `L.find(=><)=false:20000`, four rows `40000`).
            let rec = self.page_rec(part);
            if stands && let Some(last) = self.view_rows(&rec, MEASURED_ROWS as usize)?.pop() {
                rec.borrow_mut().fields = last.into();
            }
            found = self.nav_find(part, "=><")?;
        }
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

    /// A top-level Card or Document over a stored table, without extension or subscriber, that the test opened with OpenEdit and did not switch,
    /// on a stored row it holds no edit of; the control is bound to a page variable.
    fn host_of_measured_reread(&self, host: &St, control: usize) -> bool {
        let engine = self.engine();
        let variable = matches!(page_of(&engine, host).controls[control].binding, ir::Binding::Var(_));
        if !self.has_source(host) || self.page_rec(host).borrow().temporary {
            return false;
        }
        let h = host.borrow();
        variable
            && matches!(
                engine.object_facts[h.object as usize].page_type,
                Some(ir::PageType::Card | ir::PageType::Document)
            )
            && h.host.is_none()
            && h.test_open_edit()
            && !h.mode_switched_since_open
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.dirty
            && page_of(&engine, host).extensions.is_empty()
            && !engine.events.any_subscriber_of(h.object as usize)
    }

    /// An unlinked ListPart that says `InsertAllowed = false` and not `Editable = false`, with no row trigger but
    /// OnFindRecord and OnNextRecord (both or neither), no extension and no subscriber, without an edit, that is the
    /// Provider of one CardPart in the FactBoxes area, linked by `field()` entries.
    fn measured_reread_provider(&self, host: &St, control: usize, part: &St) -> bool {
        let engine = self.engine();
        let host_page = page_of(&engine, host);
        let linked: Vec<_> = host_page
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| c.part_link.as_ref().is_some_and(|l| l.provider == Some(control)))
            .collect();
        // One CardPart in a FactBox, linked by `field()` entries only.
        let linked_card_part = linked.len() == 1
            && linked.iter().all(|&(i, c)| {
                c.factbox
                    && c.part_link.as_ref().is_some_and(|l| {
                        l.view.is_none()
                            && !l.entries.is_empty()
                            && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
                    })
                    && Self::shown_part(host, i).is_some_and(|p| {
                        let object = p.borrow().object as usize;
                        self.has_source(&p)
                            && self.engine.object_facts[object].page_type_lower() == "cardpart"
                            && self.measured_fact_box_source(&p)
                            && p.borrow().parts.is_empty()
                            && !self.part_is_provider(host, i)
                            && page_of(&engine, &p).extensions.is_empty()
                            && !engine.events.any_subscriber_of(object)
                    })
            });
        // Neither `SubPageLink`, `SubPageView` nor `Provider` of its own.
        let unlinked = host_page.controls[control]
            .part_link
            .as_ref()
            .is_none_or(|l| l.entries.is_empty() && l.view.is_none() && l.provider.is_none());
        let object = part.borrow().object as usize;
        let state = {
            let c = part.borrow();
            c.open && !c.draft && !c.dirty && c.parts.is_empty()
        };
        self.part_is_provider(host, control)
            && !host_page.controls[control].factbox
            && self.has_repeater(part)
            && linked_card_part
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
            // A stored Provider is measured without them only.
            && (self.page_rec(part).borrow().temporary || !self.declares(part, "onfindrecord"))
    }

    /// A temporary FactBox with OnFindRecord, or a stored one without it; neither with OnNextRecord.
    fn measured_fact_box_source(&self, part: &St) -> bool {
        let temporary = self.page_rec(part).borrow().temporary;
        temporary == self.declares(part, "onfindrecord") && !self.declares(part, "onnextrecord")
    }

    /// Whether part `st` shows no row since the read of its `Update`.
    pub(super) fn stays_without_row_after_update(&mut self, st: &St) -> Result<bool, Signal> {
        let flagged = {
            let s = st.borrow();
            s.update_reread_no_row && s.cursor == Cursor::None
        };
        Ok(flagged && !self.rec_holds_a_row(st)?)
    }
}
