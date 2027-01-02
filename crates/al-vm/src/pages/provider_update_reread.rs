//! A Provider part's `CurrPage.Update` that its host's page-variable field asked for in its OnValidate: the part reads its
//! rows again, and the parts linked to it follow, also to no row (al-runner issue 12635). Entry points:
//! `reread_provider_after_update` (by `controls.rs` `control_set_value`), `stays_without_row_after_update`
//! (`end_move_no_read.rs`).
//!
//! Measured by corpus PRs 3129, 3158, 3183 and 3219 (objects/page/properties/provider/FpeProviderEmptyTests.Codeunit.al, the same on BC 27.5,
//! 28.5 and 29.0), assumption `provider-update-rereads-part`: the part asks OnFindRecord `=>`, and `=><` when that finds
//! nothing (`=><` alone when it stood on no row), reads its rows, and each linked part follows. `First()` on a part the
//! read left without a row answers No and runs nothing.
//! A part with row triggers (corpus PRs 3129, 3264, 3275, and 3318 "FPE Row Trigger Tests") reads again in the cells of
//! `row_trigger_cell`, and runs OnAfterGetCurrRecord twice on a blank record when it finds none.

use super::*;

const ENTRY: al_builtins::assumptions::Assumption = al_builtins::assumptions::Assumption::ProviderUpdateRereadsPart;

/// A Provider part that showed no row as a SetValue began: the rows of its view then, and whether a filter was set.
#[derive(Clone, Copy)]
pub(super) struct PartWithoutRow {
    control: usize,
    rows: i32,
    filtered: bool,
}

/// The most rows an insert into an emptied part is measured with.
const MEASURED_INSERTED_ROWS: i32 = 2;
/// The part is measured holding none to four rows.
const MEASURED_ROWS: i32 = 4;
/// With row triggers: the most rows on the base part (Card host, temporary with OnFindRecord, both triggers), and the most
/// on a part that differs from it in one of those.
const MOST_ROWS_TRIGGERS_BASE: i32 = 6;
const MOST_ROWS_TRIGGERS_ONE_OFF: i32 = 2;

impl Session {
    pub(super) fn reread_provider_after_update(
        &mut self,
        host: &St,
        control: usize,
        part_updates: &[(usize, bool)],
        host_refreshed: bool,
        before: &[PartWithoutRow],
    ) -> Result<(), Signal> {
        // A part that was asked to `Update` is no longer one that showed no row since the open.
        for &(asked, _) in part_updates {
            if let Some(part) = Self::shown_part(host, asked) {
                part.borrow_mut().provider_empty_since_open = false;
            }
        }
        // One `Update` of one part, with and without the save; more asks are not measured.
        if part_updates.is_empty() && !host_refreshed {
            return self.show_row_inserted_without_update(host, control, before);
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
        if !part.borrow().refresh.asked_by_update() || !self.measured_reread_provider(host, part_control, &part) {
            return Ok(());
        }
        let rows = self.view_row_count(&part)?;
        let triggers = self.has_row_triggers(&part);
        if triggers && !self.row_trigger_cell(host, &part, save, rows) {
            return Ok(());
        }
        if (rows > MEASURED_ROWS && !triggers)
            || (rows == 0 && part.borrow().cursor == Cursor::None && !triggers)
            // `Update(true)` is measured on the Card host over the temporary part with OnFindRecord only
            // (corpus-pr3129:"FPE Provider Empty Tests"/UpdateTrue_ProviderLosesItsRows_FactBoxGroupIsHidden).
            || (save && !(self.card_host(host) && self.temporary_with_find(&part)))
            || (rows > 0 && !self.measured_reread_with_rows(host, &part, save, rows, Self::found(before, part_control))?)
        {
            return Ok(());
        }
        al_builtins::assumptions::assume(ENTRY);
        part.borrow_mut().refresh.cancel();
        let had_row = part.borrow().cursor != Cursor::None;
        self.read_provider_from_its_row(&part)?;
        let no_row = part.borrow().cursor == Cursor::None;
        part.borrow_mut().update_reread_no_row = no_row;
        // A part that had no row and finds none: its linked part runs nothing
        // (corpus-pr3219:"FPE Provider Empty Tests"/UpdateFalse_ProviderStillWithoutRows_ReadsOnceAndStaysHidden,
        // corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_PartWithRowTriggersNoRows_FactBoxGroupIsHidden).
        if no_row && !had_row {
            return Ok(());
        }
        if !no_row {
            self.find_first_after_no_row(host, part_control, false);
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
    fn measured_reread_with_rows(
        &mut self,
        host: &St,
        part: &St,
        save: bool,
        rows: i32,
        before: Option<PartWithoutRow>,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(part);
        let stands = part.borrow().cursor == Cursor::Row;
        if stands {
            let key = self.row_key(&rec)?;
            let table = self.table(&rec)?;
            let triggers = self.has_row_triggers(part);
            // With row triggers the part is measured standing on its first row.
            let places = if rows == 3 && !triggers { 3 } else { 1 };
            let view = self.view_rows(&rec, places)?;
            if !view
                .iter()
                .any(|fields| Self::same_key(&table.primary_key(fields), &key))
            {
                return Ok(false);
            }
            // With row triggers the shape and the count are admitted by `row_trigger_cell`.
            if rows == 1 || triggers {
                return Ok(true);
            }
        } else {
            if rows != 1 || save || !part.borrow().update_reread_no_row {
                return Ok(false);
            }
            // With row triggers a row coming back is measured with OnFindRecord.
            if self.has_row_triggers(part) {
                return Ok(self.declares(part, "onfindrecord"));
            }
            // With OnFindRecord the trigger that brings the row back may ask the Update itself; without it the row was
            // back before the trigger. A Document host and a stored part are measured in part: see the entry.
            return Ok(if self.declares(part, "onfindrecord") {
                true
            } else {
                self.card_host(host) && before.is_some_and(|b| b.rows > 0)
            });
        }
        Ok(!save && self.card_host(host) && self.temporary_with_find(part))
    }

    /// The measured cells of a part with row triggers (corpus-pr3318:"FPE Row Trigger Tests"). The base part (Card host,
    /// temporary with OnFindRecord, both triggers): none to six rows
    /// (UpdateFalse_PartWithRowTriggersNoRows_FactBoxGroupIsHidden, UpdateFalse_PartWithRowTriggersSixRows_FactBoxStays),
    /// `Update(true)` up to two (UpdateTrue_PartWithRowTriggersTwoRows_FactBoxStays). A Document host, one trigger only, or
    /// another source, one of them at a time: one or two rows, `Update(false)`, or no row left on a part standing on one
    /// (UpdateFalse_DocumentHostPartWithRowTriggersTwoRows_FactBoxStays,
    /// UpdateFalse_PartWithOnAfterGetRecordOnlyTwoRows_FactBoxStays,
    /// UpdateFalse_StoredPartRowTriggersTwoRows_FactBoxStays).
    fn row_trigger_cell(&mut self, host: &St, part: &St, save: bool, rows: i32) -> bool {
        let off_base = [
            !self.card_host(host),
            !(self.declares(part, "onaftergetrecord") && self.declares(part, "onaftergetcurrrecord")),
            !self.temporary_with_find(part),
        ];
        match off_base.iter().filter(|off| **off).count() {
            0 => rows <= MOST_ROWS_TRIGGERS_BASE && !(save && (rows == 0 || rows > MOST_ROWS_TRIGGERS_ONE_OFF)),
            1 => {
                // Asked again while it stands on no row is measured on the base part only; a row coming back is measured.
                !save && rows <= MOST_ROWS_TRIGGERS_ONE_OFF && (rows > 0 || part.borrow().cursor == Cursor::Row)
            }
            _ => false,
        }
    }

    /// Whether the reread here takes a part with row triggers that holds no row, which the read of a stored part that
    /// asked its `Update` (`part_reads_again.rs`) would otherwise make with one OnAfterGetCurrRecord
    /// (corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_StoredPartRowTriggersOneRow_Deleted_FactBoxGroupIsHidden).
    pub(super) fn provider_reread_takes_emptied(
        &mut self,
        host: &St,
        control: usize,
        part_control: usize,
        part: &St,
        part_updates: &[(usize, bool)],
        host_refreshed: bool,
    ) -> Result<bool, Signal> {
        Ok(!host_refreshed
            && part_updates == [(part_control, false)]
            && Self::shown_part(host, part_control).is_some()
            && part.borrow().cursor == Cursor::Row
            && self.has_row_triggers(part)
            && self.host_of_measured_reread(host, control)
            && self.measured_reread_provider(host, part_control, part)
            && self.view_row_count(part)? == 0
            && self.row_trigger_cell(host, part, false, 0))
    }

    fn has_row_triggers(&self, part: &St) -> bool {
        self.declares(part, "onaftergetrecord") || self.declares(part, "onaftergetcurrrecord")
    }

    fn card_host(&self, host: &St) -> bool {
        self.engine.object_facts[host.borrow().object as usize].page_type == Some(ir::PageType::Card)
    }

    fn temporary_with_find(&mut self, part: &St) -> bool {
        self.page_rec(part).borrow().temporary && self.declares(part, "onfindrecord")
    }

    fn found(before: &[PartWithoutRow], control: usize) -> Option<PartWithoutRow> {
        before.iter().copied().find(|b| b.control == control)
    }

    /// The parts a read left without a row, as a SetValue of `host` begins.
    pub(super) fn parts_without_row(&mut self, host: &St) -> Result<Vec<PartWithoutRow>, Signal> {
        let mut found = Vec::new();
        for (control, part) in self.shown_and_hidden_parts(host) {
            let without = {
                let p = part.borrow();
                (p.provider_loaded_no_row || p.update_reread_no_row) && p.cursor == Cursor::None
            };
            if without {
                let filtered = !self.page_rec(&part).borrow().filters.is_empty();
                let rows = self.view_row_count(&part)?;
                // Rows in its view, shown or not: the part is no longer one that had none since the open.
                if rows > 0 {
                    part.borrow_mut().provider_empty_since_open = false;
                }
                found.push(PartWithoutRow {
                    control,
                    rows,
                    filtered,
                });
            }
        }
        Ok(found)
    }

    fn shown_part(host: &St, control: usize) -> Option<St> {
        host.borrow()
            .parts
            .iter()
            .find(|(i, _)| *i == control)
            .map(|(_, part)| part.clone())
    }

    /// A temporary Provider part that shows no row, whose Rec the host's trigger put on a row of its view (an Insert): it
    /// shows that row and the FactBox follows, without an `Update`. Measured: a part without OnFindRecord that a reread
    /// left without a row, up to two rows (corpus-pr3183:"FPE Provider Empty Tests"/NoUpdate_ProviderRowsInserted_FirstAnswersYes,
    /// corpus-pr3219:"FPE Provider Empty Tests"/NoUpdate_TwoRowsInsertedIntoAnEmptiedProvider_FirstAnswersYes), and one row
    /// into a part empty since the open, without OnFindRecord
    /// (corpus-pr3219:"FPE Provider Empty Tests"/NoUpdate_RowInsertedIntoAProviderEmptyAtOpen_FactBoxGroupShows) or with it,
    /// which is asked `=` first, and nothing follows when it answers no
    /// (corpus-pr3245:"FPE Provider Empty Tests"/NoUpdate_RowInsertedIntoAFindProviderThatHidesIt_FactBoxStaysHidden,
    /// corpus-pr3219:"FPE Provider Empty Tests"/UpdateFalse_RowInsertedIntoAFindProviderEmptyAtOpen_FactBoxGroupShows).
    fn show_row_inserted_without_update(
        &mut self,
        host: &St,
        control: usize,
        before: &[PartWithoutRow],
    ) -> Result<(), Signal> {
        for (part_control, part) in self.shown_and_hidden_parts(host) {
            let (at_open, after_reread, on_row) = {
                let p = part.borrow();
                (
                    p.provider_loaded_no_row && p.provider_empty_since_open,
                    p.update_reread_no_row,
                    p.cursor != Cursor::None,
                )
            };
            let finds = self.declares(&part, "onfindrecord");
            if on_row || !(at_open || after_reread && !finds) || self.has_row_triggers(&part) {
                continue;
            }
            // An insert: the view had no row and no filter as the trigger began.
            let inserted = Self::found(before, part_control).is_some_and(|b| b.rows == 0 && !b.filtered);
            if !inserted
                || !self.page_rec(&part).borrow().filters.is_empty()
                || !self.card_host(host)
                || Self::shown_part(host, part_control).is_none()
                || !self.page_rec(&part).borrow().temporary
                || !self.host_of_measured_reread(host, control)
                || !self.measured_reread_provider(host, part_control, &part)
            {
                continue;
            }
            let most = if at_open { 1 } else { MEASURED_INSERTED_ROWS };
            let Some(first) = self.first_row_after_insert(&part, most)? else {
                continue;
            };
            al_builtins::assumptions::assume(ENTRY);
            if finds {
                self.read_found_row(&part)?;
            } else {
                // It stands on the first row, wherever the inserts left Rec
                // (corpus-pr3245:"FPE Provider Empty Tests"/NoUpdate_TwoRowsInsertedWithRecOnTheSecond_StandsOnTheFirstRow).
                self.page_rec(&part).borrow_mut().fields = first.into();
                self.read_rows_around_found(&part, false)?;
            }
            if part.borrow().cursor != Cursor::Row {
                continue;
            }
            {
                let mut p = part.borrow_mut();
                p.provider_loaded_no_row = false;
                p.provider_empty_since_open = false;
            }
            self.find_first_after_no_row(host, part_control, at_open);
            let synced = self.sync_dependents(&part);
            for (_, linked) in self.shown_and_hidden_parts(host) {
                linked.borrow_mut().find_first_after_no_row = false;
            }
            synced?;
        }
        Ok(())
    }

    fn blank_rec(&mut self, part: &St) {
        let rec = self.page_rec(part);
        let blank = self.initial_fields(rec.borrow().table as usize);
        rec.borrow_mut().fields = blank;
    }

    /// A blank Rec carrying the values its filters name.
    fn blank_rec_under_filters(&mut self, part: &St) -> Result<(), Signal> {
        self.blank_rec(part);
        self.stamp_from_filters(part, false)
    }

    /// OnFindRecord `=` on the row Rec is on; the part then stands on it, with no read of the rows around it.
    fn read_found_row(&mut self, part: &St) -> Result<(), Signal> {
        if !self.nav_find(part, "=")? {
            return Ok(());
        }
        part.borrow_mut().cursor = Cursor::Row;
        let row = self.read_window_row(part)?;
        let mut p = part.borrow_mut();
        p.update_reread_no_row = false;
        p.window.set_rows(vec![row]);
        p.window.from_start = true;
        p.window.above_unread = false;
        p.window.eof = true;
        p.window.read_to_end = true;
        Ok(())
    }

    /// The first row of the part's view, of at most `most`, when Rec is on one of them.
    fn first_row_after_insert(&mut self, part: &St, most: i32) -> Result<Option<Vec<Value>>, Signal> {
        if !(1..=most).contains(&self.view_row_count(part)?) || !self.rec_holds_a_row(part)? {
            return Ok(None);
        }
        let rec = self.page_rec(part);
        let table = self.table(&rec)?;
        let key = self.row_key(&rec)?;
        let view = self.view_rows(&rec, most as usize)?;
        let on_one = view
            .iter()
            .any(|fields| Self::same_key(&table.primary_key(fields), &key));
        Ok(view.into_iter().next().filter(|_| on_one))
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
            // With several rows and no row triggers the second find starts on the last row of the view (
            // corpus-pr3183:"FPE Provider Empty Tests"/UpdateFalse_TwoRowProviderHidesAll_FactBoxFollows
            // `L.find(=><)=false:20000`, four rows `40000`). With row triggers it starts where Rec is
            // (corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_PartWithRowTriggersSixRows_HiddenByFind_FactBoxGroupIsHidden
            // `L.find(=><)=false:10000`).
            let rec = self.page_rec(part);
            if stands && !self.has_row_triggers(part) {
                if let Some(last) = self.view_rows(&rec, MEASURED_ROWS as usize)?.pop() {
                    rec.borrow_mut().fields = last.into();
                }
            } else if stands && !rec.borrow().filters.is_empty() && self.view_row_count(part)? == 0 {
                // Under a filter that leaves no row, the record the find starts from carries the filter value
                // (corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_PartWithRowTriggersOneRow_Filtered_FactBoxGroupIsHidden
                // `L.find(=><)=false:1`).
                self.blank_rec_under_filters(part)?;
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
            if self.has_row_triggers(part) {
                self.blank_rec_under_filters(part)?;
            } else {
                self.blank_rec(part);
            }
            part.borrow_mut().cursor = Cursor::None;
            // Twice on the blank record, also when it already stood on no row (
            // corpus-pr3275:"FPE Provider Empty Tests"/UpdateFalse_ProviderWithRowTriggersAlreadyWithoutRow_RunsAfterGetCurrRecordTwiceAgain,
            // corpus-pr3129:"FPE Provider Empty Tests"/UpdateFalse_ProviderWithRowTriggers_RunsAfterGetCurrRecordTwice).
            if self.has_row_triggers(part) {
                self.part_current_record_triggers(part)?;
                self.blank_rec_under_filters(part)?;
                self.part_current_record_triggers(part)?;
                // What the triggers wrote or asked on the blank record changes nothing that follows
                // (corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_PartWithRowTriggersOneRow_HiddenByFindKeyAssignedOnBlank_FactBoxGroupIsHidden,
                // corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_PartWithRowTriggersOneRow_HiddenByFindUpdateAskedOnBlank_FactBoxGroupIsHidden).
                self.blank_rec_under_filters(part)?;
                part.borrow_mut().refresh.cancel();
            }
            return Ok(());
        }
        self.read_rows_around_found(part, false)
    }

    /// The parts linked to `provider` that show no row for it find their first row with OnFindRecord(`-`) as they fill
    /// again (`set1` `B.find(-):0[10000]`).
    fn find_first_after_no_row(&self, host: &St, provider: usize, empty_since_open: bool) {
        let engine = self.engine();
        let page = page_of(&engine, host);
        for (i, part) in self.shown_and_hidden_parts(host) {
            let linked = page.controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider == Some(provider));
            let mut p = part.borrow_mut();
            // A part empty since the open passed its own new line, whose blank row a linked part may stand on.
            if linked && (empty_since_open || p.cursor == Cursor::None && p.link_names_no_row) {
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

    /// An unlinked ListPart that says `InsertAllowed = false` and not `Editable = false`, with OnFindRecord and
    /// OnNextRecord both or neither, with or without OnAfterGetRecord and OnAfterGetCurrRecord, no extension and no subscriber, without an edit, that is the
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
            && self.page_rec(part).borrow().key == 0
            && self.page_rec(part).borrow().ascending
            && page_of(&engine, part).extensions.is_empty()
            && !engine.events.any_subscriber_of(object)
            // Row triggers, either or both: on Card and Document, over a temporary part with or without OnFindRecord and a
            // stored one without (corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_StoredPartRowTriggersOneRow_FactBoxStays,
            // corpus-pr3318:"FPE Row Trigger Tests"/UpdateFalse_PartWithOnAfterGetRecordOnlyOneRow_FactBoxStays).
            // A stored Provider is measured without OnFindRecord only.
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
