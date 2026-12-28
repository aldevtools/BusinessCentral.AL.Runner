//! The loads of an editable linked ListPart of a lookup that holds more rows than the client's first load (`landed_part_reads.rs` has
//! the rule for the row it stands on). Entry points: `link_reads_second_load`, `landed_part_reads_held_loads`, `read_next_load`.
//!
//! A cell `<shape>/<cell>` is a cell of the round 5 apps of runner PR 12109; part of them is in corpus-pr2922:"SFR5 Link Value Part Tests"
//! and corpus-pr2922:"SFR5 Row Border Part Tests". A load is full from 20 rows on (1, 2, 10, 19, 20, 21 and 45 rows are measured).
//!
//! One load after the first starts the same way everywhere: the pending read of the row the part stands on, the read of the last row
//! held, then the new rows (KAP3E/SLNK_OK_45 `R70 N1=1:71 R71 ... R90`, upward KDP1E/SLNK_SEL2_OK_45 `2R51 2R71 ... 2R91 2R51 2R91 ...`).
//! No new row leaves no read pending (KAP3E/SLNK_OK_20 `R70 N1=0:70] OK[]`). Who asks for it:
//! - the SetValue on a linking field: one more load;
//! - the test filter of a descending part with OnFindRecord: one more (FDP2E/G_PACT2_OK_45);
//! - `Last()`: every row to the end (BAP1E/LAST2_SEL2_OK_45 `LAST2=1[2R20 ... 2R45]`), also on a part that is not editable
//!   (BAP1R/G_LAST2_SEL2_OK_21 `LAST2=1[2R1 2R20 2R21]`);
//! - the part's own action: downward as many loads as the part held, upward every load to the first row of the view
//!   (FDP2E/PACT2_OK_45).
//!
//! A part that is not editable reads its first load alone after a filter, after its action (FDP2R/G_PACT2_OK_45, FDP2R/PACT2_OK_45) and
//! after an action of the host (HOQAP1R, HOQDP1R, HOKAP1R and HOKDP1R/LAST_HACT_SEL_OK_21 and _45).

use super::state::row_block::{LoadRows, fills_a_load, load_size};
use super::*;
use std::cmp::Ordering;

impl Session {
    /// Whether the view of the part `st` may hold rows past the full load it read last, below it or above it. Without OnFindRecord
    /// the client knows the end of the view (KAP1E/SLNK_OK_20 reads 20 rows and nothing more).
    pub(super) fn rows_past_load(&mut self, st: &St, down: bool) -> Result<bool, Signal> {
        let above = self.rows_held_above(st)?;
        let (held, full) = {
            let p = st.borrow();
            let full = match down {
                true => fills_a_load(p.window.len() - above) && !p.window.eof,
                false => fills_a_load(above) && !p.window.from_start,
            };
            (p.window.len(), full)
        };
        Ok(full && (self.declares(st, "onfindrecord") || self.view_row_count(st)? as usize > held))
    }

    /// `rows_past_load` for a load that only an editable part reads.
    pub(super) fn next_load_due(&mut self, st: &St, down: bool) -> Result<bool, Signal> {
        Ok(self.editable_part(st)? && self.rows_past_load(st, down)?)
    }

    /// Whether an Update is measured on the part `st`, sorted by another key than the primary key, on the last row it holds: a part
    /// without OnFindRecord sorted by its link field alone. With more rows than a load on a part that is not editable, in both orders,
    /// after the host's Update or the part's own (HOKAP1R and HOKDP1R/LAST_M2_SEL_OK_21 and _45, LAST_M3_SEL_OK_21 and _45). With
    /// fewer only where the host's Update keeps the part on its row (`host_keeps_row`, `host_update_keeps_part_row`): less than a
    /// load in both orders (HOKAP1E, HOKAP1R, HOKDP1E and HOKDP1R/LAST_M2_SEL_OK_2, _3, _10 and _19), one full load in descending
    /// order (HOKDP1E/LAST_M2_SEL_OK_20). After its own Update with fewer rows BC reads a row less than the rule
    /// (HOKAP1R/LAST_M3_SEL_OK_2 `M3[hVal R2 R2 R1]`).
    pub(super) fn update_measured_on_last_row(&self, st: &St, host_keeps_row: bool) -> Result<bool, Signal> {
        let measured = match st.borrow().window.len().cmp(&load_size()) {
            Ordering::Less => host_keeps_row,
            Ordering::Equal => host_keeps_row && !self.page_rec(st).borrow().ascending,
            Ordering::Greater => !self.editable_part(st)?,
        };
        Ok(measured
            && !self.declares(st, "onfindrecord")
            && self.sorted_by_link_field(st)?
            && self.stands_on(st, st.borrow().window.last())?)
    }

    /// Whether the sort key of the part `st` is the one field its SubPageLink binds.
    fn sorted_by_link_field(&self, st: &St) -> Result<bool, Signal> {
        let (host, control) = Self::tree_root(st);
        let engine = self.engine();
        let link = control.and_then(|c| page_of(&engine, &host).controls[c].part_link.as_ref());
        let rec = self.page_rec(st);
        let key = &self.table(&rec)?.keys[rec.borrow().key];
        Ok(link
            .is_some_and(|l| matches!(l.entries.as_slice(), [ir::LinkEntry::Field(bound, _)] if key[..] == [*bound])))
    }

    /// How many rows the part `st` holds above the row it stands on.
    fn rows_held_above(&self, st: &St) -> Result<usize, Signal> {
        let stands_on = self.row_key(&self.page_rec(st))?;
        let p = st.borrow();
        Ok(p.window
            .iter()
            .position(|w| Self::same_key(&w.key, &stands_on))
            .unwrap_or(0))
    }

    /// The part `st` reads on from the last row it holds, or upward from the first one, and stands on its row again.
    pub(super) fn read_next_load(&mut self, st: &St, down: bool, how: LoadRows) -> Result<(), Signal> {
        self.read_pending_row(st)?;
        let rec = self.page_rec(st);
        let stood_on = rec.borrow().fields.clone();
        let held = {
            let p = st.borrow();
            let row = if down { p.window.last() } else { p.window.first() };
            row.map(|w| w.stored.clone())
        };
        if let Some(row) = held {
            rec.borrow_mut().fields = row.into();
            self.read_row(st)?;
        }
        let mut rows = Vec::new();
        while how.reads_on(rows.len()) && self.nav_next(st, if down { 1 } else { -1 })? {
            rows.push(self.read_window_row(st)?);
        }
        rec.borrow_mut().fields = stood_on;
        let stands_on = self.row_key(&rec)?;
        let ends = how.shows_the_end(rows.len());
        let mut p = st.borrow_mut();
        if rows.is_empty() {
            p.agr_row = Some(stands_on);
        }
        if down {
            rows.into_iter().for_each(|w| p.window.push(w));
            p.window.eof = ends;
            p.window.whole = ends && (p.window.from_start || p.find_window_at_view_start);
            p.window.read_to_end = ends;
        } else {
            rows.reverse();
            rows.extend(p.window.iter().cloned());
            p.window.set_rows(rows);
            p.window.from_start = ends;
            p.window.above_unread = !ends;
        }
        Ok(())
    }

    /// The SetValue on a linking field of `host` loaded the new rows of `part`: one more load follows a full one.
    pub(super) fn link_reads_second_load(&mut self, host: &St, part: &St) -> Result<(), Signal> {
        if !Self::host_field_written(host, part) || !self.is_landed_part(part) {
            return Ok(());
        }
        for down in [true, false] {
            if self.next_load_due(part, down)? {
                return self.read_next_load(part, down, LoadRows::ALoad);
            }
        }
        Ok(())
    }

    /// How many loads downward the rows the part `st` holds took. A full load that did not show the end counts once, the one after
    /// it that brought no row counts as well (KAP3E/SLNK_SEL2_OK_20).
    pub(super) fn loads_held(st: &St) -> usize {
        let p = st.borrow();
        (p.window.len() + usize::from(p.window.eof)).div_ceil(load_size())
    }

    /// After an action or an Update read the first load again: the other loads of an editable part.
    pub(super) fn landed_part_reads_held_loads(&mut self, st: &St, loads: usize) -> Result<(), Signal> {
        for _ in 1..loads {
            if self.next_load_due(st, true)? {
                self.read_next_load(st, true, LoadRows::ALoad)?;
            }
        }
        while self.next_load_due(st, false)? {
            self.read_next_load(st, false, LoadRows::ALoad)?;
        }
        Ok(())
    }
}
