//! How a part reads again after a host field's validate wrote the part's table (runner issues 11038, 11049): the reads
//! themselves. Why and what a part reads is decided in `part_reads_again.rs`.
//! Measured by the probe branch probe-part-reload-r1 (commit 6c663c4a6, 203 cells; local BC, identical values and logs on
//! every supported major), served under assumption `host-validate-writes-part-rows` until its pull request (corpus PR 2430) is pinned.
//!
//! Owner of: the reads (`PartRead`, `run_part_read`, `reread_part_in_place`).
use super::state::row_block::load_size;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

const ENTRY: Assumption = Assumption::HostValidateWritesPartRows;

/// The rows a part reads in one load (S1Counts N60: `rB01..rB40` then `rB01;rB01;cB01`).
pub(super) const PART_LOAD: usize = 40;

/// Which pinned read-again `reread_part_in_place` is: after a host `CurrPage.SaveRecord` (views of 2 to 4 rows, QiHostSaveParts)
/// or after a validate wrote the part's table (views of 2 to 40 rows).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Reread {
    AfterSaveRecord,
    AfterValidateWrite,
}

impl Reread {
    fn rows(self) -> std::ops::RangeInclusive<usize> {
        match self {
            Reread::AfterSaveRecord => 2..=4,
            Reread::AfterValidateWrite => 2..=PART_LOAD,
        }
    }
    fn walk_cap(self) -> usize {
        *self.rows().end()
    }
}

/// What a part reads for the statements on its table.
pub(super) enum PartRead {
    /// ModifyAll or a filtered DeleteAll: the loaded rows, then the standing row (`stand`) twice. From the first row this is
    /// the part's own load (`sync_part`).
    Pass { stand: Vec<Value> },
    /// A row read `r c` (the standing row, `stands`) or `r r c` (another row; the standing row is as it was).
    Row { row: Vec<Value>, stands: bool },
    /// The standing row went: the row that now stands is read `r r c`.
    Replaced { row: Vec<Value> },
    /// A row other than the standing one went: nothing is read.
    Gone,
}

impl Session {
    /// Part `child` (control `control` of `host`) reads what `admit_part_read` admitted (assumption `ENTRY`).
    pub(super) fn run_part_read(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        read: PartRead,
    ) -> Result<(), Signal> {
        assume(ENTRY);
        self.part_reads(host, control, child, read, false)?;
        child.borrow_mut().host_write_served = true;
        Ok(())
    }

    /// The reads of `read` themselves; the caller names what measured them. `finds`: the part's OnFindRecord runs with '=' before
    /// the last read of the row (corpus pull request 2724, `NPX R2 Other Trigger Tests` `H3_Find_*_UpdateTrue` `item log`).
    pub(super) fn part_reads(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        read: PartRead,
        finds: bool,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        match read {
            PartRead::Gone => {
                // The rows the client holds stay (S7 `Cmd_DEL_*`: the walk reads each row `r r c`, the standing row not at all).
                let shown = rec.borrow().fields.to_vec();
                self.part_window_rebuild(child, vec![(table.primary_key(&shown), shown)])?;
            }
            PartRead::Pass { stand } => {
                let first_stands = self
                    .view_rows(&rec, 1)?
                    .first()
                    .is_some_and(|f| Self::same_key(&table.primary_key(f), &table.primary_key(&stand)));
                rec.borrow_mut().fields = stand.into();
                if first_stands {
                    self.sync_part(host, control, child)?;
                } else {
                    self.reread_part_in_place(child, Reread::AfterValidateWrite)?;
                }
            }
            PartRead::Row { row, stands } => {
                let (shown, xrec) = (rec.borrow().fields.to_vec(), self.page_xrec_fields(child));
                // Each read starts from the stored row: a trigger that changes Rec shows its change once (S4 `*` after one read).
                rec.borrow_mut().fields = row.clone().into();
                if !stands {
                    self.populate_current(child)?;
                    rec.borrow_mut().fields = row.clone().into();
                }
                self.part_finds_row_read(child, &row, finds)?;
                self.populate_current(child)?;
                // A part that does not stand on the row read keeps what it holds of its own row, and the mark with it.
                if stands {
                    Self::drop_row_written_under_page(child);
                }
                self.part_current_record_triggers(child)?;
                let read_shown = rec.borrow().fields.to_vec();
                if !stands {
                    rec.borrow_mut().fields = shown.into();
                    self.set_xrec_fields(child, xrec);
                }
                self.part_window_rebuild(child, vec![(table.primary_key(&read_shown), read_shown)])?;
            }
            PartRead::Replaced { row } => {
                rec.borrow_mut().fields = row.clone().into();
                self.populate_current(child)?;
                rec.borrow_mut().fields = row.clone().into();
                self.part_finds_row_read(child, &row, finds)?;
                self.populate_current(child)?;
                Self::drop_row_written_under_page(child);
                self.part_current_record_triggers(child)?;
                let shown = rec.borrow().fields.to_vec();
                self.part_window_rebuild(child, vec![(table.primary_key(&shown), shown)])?;
            }
        }
        Ok(())
    }

    /// OnFindRecord('=') of a part about to read `row`, when it `finds`. A trigger that leaves the row does not change what is read.
    fn part_finds_row_read(&mut self, child: &St, row: &[Value], finds: bool) -> Result<(), Signal> {
        if !finds {
            return Ok(());
        }
        let rec = self.page_rec(child);
        let key = self.row_key(&rec)?;
        if !self.nav_find(child, "=")? || !Self::same_key(&self.row_key(&rec)?, &key) {
            rec.borrow_mut().fields = row.to_vec().into();
        }
        Ok(())
    }

    /// OnAfterGetCurrRecord of the part and its event.
    pub(super) fn part_current_record_triggers(&mut self, child: &St) -> Result<(), Signal> {
        self.page_trigger(child, "onaftergetcurrrecord", vec![])?;
        self.page_event(child, "onaftergetcurrrecordevent", None, None)?;
        Ok(())
    }

    /// The part's window after a read of single rows: the rows of its view as stored now, the rows in `shown` (key, row after
    /// OnAfterGetRecord) as the read left them. A view longer than the load keeps no window.
    fn part_window_rebuild(&mut self, child: &St, shown: Vec<(Vec<Value>, Vec<Value>)>) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let rows = self.view_rows(&rec, PART_LOAD + 1)?;
        if rows.len() > PART_LOAD {
            self.part_window_forget_all(child);
            return Ok(());
        }
        let window: Vec<WindowRow> = rows
            .into_iter()
            .map(|stored| {
                let key = table.primary_key(&stored);
                let shown = shown
                    .iter()
                    .find(|(k, _)| Self::same_key(k, &key))
                    .map_or_else(|| stored.clone(), |(_, s)| s.clone());
                WindowRow { key, stored, shown }
            })
            .collect();
        let mut c = child.borrow_mut();
        c.window.set_rows(window);
        c.window.from_start = true;
        c.window.eof = true;
        Ok(())
    }

    /// The part's rows read so far are stale: the next move reads them again from the store.
    fn part_window_forget_all(&mut self, child: &St) {
        let mut c = child.borrow_mut();
        c.window.set_rows(Vec::new());
        c.window.from_start = false;
        c.window.eof = false;
    }

    /// A part reads its rows again where it stands: the current row, the rows after it to the end of the view, the rows before
    /// it back to the start, the current row twice more, then OnAfterGetCurrRecord (testpage/parts/QiHostSaveParts.al:362 on row
    /// 10000 of 2 `L.AGR(10000);L.AGR(20000);L.AGR(10000);L.AGR(10000);L.AGCR(10000)`, :412 on row 20000 of 2 `20000;10000;
    /// 20000;20000`, :580 on row 30000 of 3 `30000;20000;10000;30000;30000`; the unlinked part of 3 and 4 rows on its first).
    /// A part that shows a row a sibling saved first reads the row it stands on (:580 `U.AGR(D1/10000 x=D1/30000)` before the
    /// read from there). The rows a caller admits (`Reread::rows`): after a host SaveRecord 2 to 4, which the
    /// corpus pins; after a validate's write 2 to 40, under assumption `host-validate-writes-part-rows`. Others are refused.
    pub(super) fn reread_part_in_place(&mut self, child: &St, how: Reread) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        let stale = child.borrow_mut().shows_sibling_save.take();
        if let Some(at) = &stale {
            rec.borrow_mut().fields = at.clone().into();
            child.borrow_mut().unpinned_state = None;
        }
        let table = self.table(&rec)?;
        let key = table.primary_key(&rec.borrow().fields);
        let Some(current) = self.stored_row(&rec)? else {
            return unsupported(
                "a part re-read after a host SaveRecord or validate whose current row is gone (not pinned)",
            );
        };
        rec.borrow_mut().fields = current.clone().into();
        let mut after = Vec::new();
        while self.nav_next(child, 1)? {
            after.push(rec.borrow().fields.to_vec());
            if after.len() > how.walk_cap() {
                break;
            }
        }
        rec.borrow_mut().fields = current.clone().into();
        let mut before = Vec::new();
        while self.nav_next(child, -1)? {
            before.push(rec.borrow().fields.to_vec());
            if before.len() > how.walk_cap() {
                break;
            }
        }
        let rows = 1 + after.len() + before.len();
        if !how.rows().contains(&rows) {
            return unsupported(format!(
                "a part re-read after a host SaveRecord or validate with {rows} rows in its view (not pinned)"
            ));
        }
        if stale.is_some() {
            rec.borrow_mut().fields = current.clone().into();
            self.populate_current(child)?;
            child.borrow_mut().agcr_xrec = Some(current.clone());
        }
        let mut order = vec![current.clone()];
        order.extend(after.iter().cloned());
        // The walk back starts with a read of the row the walk forward left (probe-part-reload-r1 S7: row 2 of 4).
        if how == Reread::AfterValidateWrite && !after.is_empty() && !before.is_empty() {
            order.push(current.clone());
        }
        order.extend(before.iter().cloned());
        order.push(current.clone());
        order.push(current.clone());
        let mut shown_current = current.clone();
        for (i, row) in order.iter().enumerate() {
            rec.borrow_mut().fields = row.clone().into();
            self.populate_current(child)?;
            if i + 1 == order.len() {
                shown_current = rec.borrow().fields.to_vec();
            }
        }
        let mut view: Vec<Vec<Value>> = before.into_iter().rev().collect();
        view.push(current.clone());
        view.extend(after);
        let window = view
            .into_iter()
            .map(|stored| crate::pages::WindowRow {
                key: table.primary_key(&stored),
                shown: if Self::same_key(&table.primary_key(&stored), &key) {
                    shown_current.clone()
                } else {
                    stored.clone()
                },
                stored,
            })
            .collect::<Vec<_>>();
        rec.borrow_mut().fields = shown_current.into();
        self.set_xrec_fields(child, current);
        {
            let mut c = child.borrow_mut();
            c.window.set_rows(window);
            c.window.from_start = true;
            c.window.eof = true;
            c.dirty = false;
        }
        Self::drop_row_written_under_page(child);
        self.part_current_record_triggers(child)?;
        Ok(())
    }

    /// The part's Update: part `child` reads from the row its client stands on. Code that moved Rec off that row
    /// (`PartKeptView::note_rec_moved`) makes BC read the client's row once first. Without OnFindRecord a client row outside
    /// the part's view is not read, and the rows come from Rec's row (corpus-pr2705:"LT PRV Part Reads Cells Tests"/H3_LfT_4RowsShown_MX,
    /// H3_LfP_4RowsShown_MU, H3_LfP_4RowsShown_MX, H3_LfP_4RowsShown_XM).
    pub(super) fn read_part_from_client_row(&mut self, child: &St, which: &str) -> Result<(), Signal> {
        let Some(row) = child.borrow_mut().part_kept_view.take_client_row() else {
            return self.read_part_from_its_row(child, which);
        };
        let rec = self.page_rec(child);
        let moved_to = std::mem::replace(&mut rec.borrow_mut().fields, row.into());
        if !self.declares(child, "onfindrecord") && !self.nav_find(child, "=")? {
            rec.borrow_mut().fields = moved_to;
            return self.read_part_from_its_row(child, "=><");
        }
        // A view in another key reads its standing row in `read_part_from_its_row`.
        if rec.borrow().key == 0 {
            self.populate_current(child)?;
        }
        self.read_part_from_its_row(child, which)
    }

    /// Part `child` reads its rows from the row its Rec stands on: OnFindRecord(`which`), the row found and the rows after it,
    /// the row found again, the rows before it (and the row found once more), OnFindRecord(`=`), the row found, then
    /// OnAfterGetCurrRecord; one load down and one load up (Full_25RowsHidden_V, _L_V). Nothing found: the part shows no row,
    /// and OnAfterGetCurrRecord runs on the blank one, twice in a host that runs modal; an editable part starts its new line as
    /// at the open (Editable_0RowsHidden_V, Editable_1RowsShown_X).
    pub(super) fn read_part_from_its_row(&mut self, child: &St, which: &str) -> Result<(), Signal> {
        {
            let mut c = child.borrow_mut();
            c.window.clear();
            c.window.from_start = false;
            c.window.whole = false;
            c.window.eof = false;
            c.part_kept_view.take_client_row();
            c.pending = None;
            c.stale = false;
            c.draft = false;
            c.placeholder_line = false;
        }
        let rec = self.page_rec(child);
        // A view in another key than the primary key reads the standing row before `=>` and the found row before `=` once more
        // (TwoParts_LinesShown_n_U; of link field, SaveValues, sorting and filter only the sorting does it).
        let other_key = rec.borrow().key != 0;
        if other_key && which != "=><" {
            self.populate_current(child)?;
        }
        let mut found = self.nav_find(child, which)?;
        let blank = self.initial_fields(rec.borrow().table as usize);
        if !found && which != "=><" {
            // A view with no row from the standing one on is asked a second time, on a blank record (Full_1RowsShown_X).
            rec.borrow_mut().fields = blank.clone();
            found = self.nav_find(child, "=><")?;
        }
        if !found {
            rec.borrow_mut().fields = blank;
            child.borrow_mut().cursor = Cursor::None;
            if child.borrow().new_line {
                return self.land_on_part_open_line_runs(child, 3);
            }
            let modal = Self::tree_root(child).0.borrow().modal;
            for _ in 0..if modal { 2 } else { 1 } {
                self.part_current_record_triggers(child)?;
            }
            return Ok(());
        }
        self.read_rows_around_found(child, other_key)
    }

    /// The rest of `read_part_from_its_row`, from the row OnFindRecord found.
    pub(super) fn read_rows_around_found(&mut self, child: &St, other_key: bool) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        {
            let mut c = child.borrow_mut();
            c.cursor = Cursor::Row;
            // A part on a row is no longer the one a reread left without (`provider_update_reread.rs`).
            c.update_reread_no_row = false;
        }
        let mut rows = vec![self.read_window_row(child)?];
        let mut eof = true;
        while self.nav_next(child, 1)? {
            rows.push(self.read_window_row(child)?);
            if rows.len() == load_size() {
                eof = false;
                break;
            }
        }
        let found = rows[0].stored.clone();
        if rows.len() > 1 {
            rec.borrow_mut().fields = found.clone().into();
            self.populate_current(child)?;
        }
        let mut above = Vec::new();
        while above.len() < load_size() && self.nav_next(child, -1)? {
            above.push(self.read_window_row(child)?);
        }
        if !above.is_empty() {
            rec.borrow_mut().fields = found.clone().into();
            self.populate_current(child)?;
        }
        rec.borrow_mut().fields = found.into();
        // The read of the current record: a part without OnAfterGetCurrRecord makes none
        // (corpus-pr2906:"LT SFL Tests"/Page_SetSelectionFilter_NoCurr_Validate_ShptRow_InvRow,
        // corpus-pr2906:"LT SFL Tests"/Page_SetSelectionFilter_PlainNoCurr_Validate_ShptRow_InvRow, corpus-pr2906:"LT SFL Tests"/Page_SetSelectionFilter_BaseShape_Validate_ShptRow_InvRow).
        if self.declares(child, "onaftergetcurrrecord") {
            if other_key {
                self.populate_current(child)?;
            }
            if self.declares(child, "onfindrecord") {
                self.nav_find(child, "=")?;
            }
            self.populate_current(child)?;
            rows[0].shown = rec.borrow().fields.to_vec();
        }
        // A full load upward says nothing of the rows above it (H2_LfT_25RowsHidden_L_V_F, H2_LfT_21RowsHidden_L_V_F `N-1=0`).
        let above_unread = above.len() == load_size();
        above.reverse();
        above.append(&mut rows);
        {
            let mut c = child.borrow_mut();
            c.window.set_rows(above);
            c.window.from_start = !above_unread;
            c.window.above_unread = above_unread;
            c.window.eof = eof;
            c.window.read_to_end = eof;
        }
        self.part_current_record_triggers(child)
    }

    /// Whether `how` is served from the rows part `st` read when the rows above them are unread: Next and Previous onto a row
    /// held, Next on the last row of the view, and First, which reads on upward (`first_above_the_window`).
    pub(super) fn moves_in_rows_read_up(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        if !st.borrow().window.above_unread {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let s = st.borrow();
        let at = |row: Option<&crate::pages::WindowRow>| row.is_some_and(|w| Self::same_key(&w.key, &key));
        Ok(match how {
            PageMethod::First => true,
            PageMethod::Next => s.window.eof || !at(s.window.last()),
            PageMethod::Previous => !at(s.window.first()),
            _ => false,
        })
    }
}
