//! The rows the client holds of a list's view (`PageState::window`) and every question about how the client loaded them.
//! Entry point: `RowBlock`. The load size constant is private here; most questions about it are asked by name. Callers that
//! still compute with one fixed load take `load_size()`: the open and arrival reads (`rows.rs`), GoToKey (`gotokey_find.rs`),
//! the reads past the window (`long_view.rs`), a list's refresh and refill and a part's own reads (`list_refresh.rs`,
//! `refill.rs`, `parts.rs`, `part_host_update.rs`, `part_find_again_at_open.rs`, `part_tree_typed.rs`) and the walk of
//! `actions.rs`.
//!
//! The load is 20 rows: the corpus pins it only between 20 and 24 (the file header of corpus:"AFT Expression Timing Tests":
//! a failing row 20 of 120 fails the open, row 30 does not, and a move to row 120 loads again).

use super::{Window, WindowRow, same_key};
use al_builtins::value::Value;
use std::ops::{Deref, DerefMut};

const LOAD: usize = 20;

/// How many rows one load reads.
pub const fn load_size() -> usize {
    LOAD
}

/// Whether `rows` rows are as many as a load reads, or more: a view of fewer ends inside one load.
pub fn fills_a_load(rows: usize) -> bool {
    rows >= LOAD
}

/// Whether an open read that steps back above its cursor row, `above` rows read so far over `from_cursor`, has more than it
/// serves (`read_rows_before_the_first`, `open_read_from_the_last_row_served`).
pub fn step_back_fills_a_load(above: usize, from_cursor: usize) -> bool {
    fills_a_load(above + from_cursor)
}

/// Whether `rows` rows are exactly what one load reads.
pub fn is_a_load(rows: usize) -> bool {
    rows == LOAD
}

/// Whether `rows` rows are more than one load reads.
pub fn exceeds_a_load(rows: usize) -> bool {
    rows > LOAD
}

/// How far a load that starts again at the last row held reads on.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum LoadRows {
    /// Up to one load of new rows: a move onto the last row held.
    ALoad,
    /// Every row to the end of the view, in one load: `Last`.
    ToEnd,
}

impl LoadRows {
    /// Whether the load reads one more row after `new_rows` new ones.
    pub fn reads_on(self, new_rows: usize) -> bool {
        self == LoadRows::ToEnd || !fills_a_load(new_rows)
    }

    /// Whether a load that brought `new_rows` new rows showed the end of the view: `ToEnd` always, `ALoad` when fewer
    /// rows came than a load reads (a full load leaves the end open, also when the view ends with its last row).
    pub fn shows_the_end(self, new_rows: usize) -> bool {
        self.reads_on(new_rows)
    }
}

/// The loaded rows, read as a `Window`, and what the reads that loaded them showed about the view.
#[derive(Default)]
pub struct RowBlock {
    rows: Window,
    /// The block holds the rows from the first row of the view on, with none missing: the page opened on its first row, or
    /// read on from there. A GoToKey reads on in blocks only then.
    pub from_start: bool,
    /// A read has run to the end of the view and read the last two rows once more.
    pub eof: bool,
    /// The block holds every row of the view, read by `Last` past a full load (see `last_past_the_window`).
    pub whole: bool,
    /// A read of a list that serves its rows from OnFindRecord and OnNextRecord ran to the end of the view (an open whose view
    /// ends inside one load, a GoToKey that read on to the end): Next on the last row then answers false without asking the
    /// page (see `move_in_client_rows`).
    pub read_to_end: bool,
    /// The cursor stands on the last row because `Last` put it there (`grow_block_last`). Every move, New and every new
    /// set of rows clears it.
    pub by_last: bool,
    /// Rows a move dropped because the table no longer has them: a load they were part of stays read.
    dropped: usize,
    /// A part read a full load upward from the row it stands on (`read_part_from_its_row`): the rows above the top row held are
    /// unread. Every new set of rows clears it.
    pub above_unread: bool,
    /// Some read of this page showed the end of the view it had then: it stays so for every later set of rows.
    end_shown: bool,
    /// The last row held came with a full load after the fill (`note_later_load`), which leaves the end of the view open
    /// also when that row is the last of it.
    end_left_open: bool,
    /// The rows a move saved, held as the save stored them (`saved_row_shown.rs`). Every new set of rows clears it, and so
    /// does a read of the row (`row_read`).
    saved_on_leave: Vec<SavedRow>,
    /// The client has read the rows again since the block was loaded (a page action, or `Last`), so a row whose save moved
    /// it in the view no longer has the place it has in the block. Every new set of rows clears it.
    pub order_read_again: bool,
    /// The cursor came back to a row a move saved, and neither the test nor page code has read it yet
    /// (`saved_row_read_by`).
    pub saved_row_unread: bool,
    /// `Last` is running.
    pub last_runs: bool,
    /// The key the GoToKey or GoToRecord that is running goes to.
    pub goes_to: Option<Vec<Value>>,
}

/// A row held as a move saved it.
pub struct SavedRow {
    pub key: Vec<Value>,
    /// What the client held of the row before: the stored row and what it showed, as read before the edit.
    stored: Vec<Value>,
    pub shown: Vec<Value>,
    /// The refresh after an action read the row again.
    pub read_again: bool,
}

impl Deref for RowBlock {
    type Target = Window;
    fn deref(&self) -> &Window {
        &self.rows
    }
}

impl DerefMut for RowBlock {
    fn deref_mut(&mut self) -> &mut Window {
        &mut self.rows
    }
}

impl RowBlock {
    /// Replaces the rows. What the reads showed about the view stays as it is.
    pub fn set_rows(&mut self, rows: Vec<WindowRow>) {
        self.rows = rows.into();
        self.by_last = false;
        self.dropped = 0;
        self.above_unread = false;
        self.saved_on_leave.clear();
        self.order_read_again = false;
    }

    /// Puts rows a read brought above the rows held, which stay as they are.
    pub fn put_above(&mut self, mut rows: Vec<WindowRow>) {
        rows.append(&mut self.rows.take());
        self.set_rows_around_held(rows);
    }

    /// Replaces the rows with `rows`, which hold every row held so far as it was, and rows a read brought beside them.
    pub fn set_rows_around_held(&mut self, rows: Vec<WindowRow>) {
        let saved = std::mem::take(&mut self.saved_on_leave);
        let order_read_again = self.order_read_again;
        self.set_rows(rows);
        self.saved_on_leave = saved;
        let rows = &self.rows;
        self.saved_on_leave.retain(|s| rows.at(&s.key).is_some());
        self.order_read_again = order_read_again;
    }

    /// A move saved the row at `at`: the block holds it as `stored`, showing `shown`.
    pub fn hold_saved(&mut self, at: usize, stored: Vec<Value>, shown: Vec<Value>) {
        let row = &mut self.rows[at];
        let (stored, shown) = (
            std::mem::replace(&mut row.stored, stored),
            std::mem::replace(&mut row.shown, shown),
        );
        let key = row.key.clone();
        if self.saved_at(at).is_none() {
            self.saved_on_leave.push(SavedRow {
                key,
                stored,
                shown,
                read_again: false,
            });
        }
    }

    /// The cursor lands on the row at `at`, by `Last` when `last_runs`: a row that is not the last one held has another place in
    /// the view now.
    pub fn last_lands_on(&mut self, at: usize) {
        self.order_read_again |= self.last_runs && at + 1 < self.rows.len();
    }

    /// The row at `at`, when the block holds it as a move saved it.
    pub fn saved_at(&self, at: usize) -> Option<&SavedRow> {
        let key = &self.rows.get(at)?.key;
        self.saved_on_leave.iter().find(|s| same_key(&s.key, key))
    }

    /// The places of the rows held as a move saved them.
    pub fn saved_rows(&self) -> Vec<usize> {
        self.saved_on_leave
            .iter()
            .filter_map(|s| self.rows.at(&s.key))
            .collect()
    }

    /// A read replaces the row at `at`.
    pub fn replace(&mut self, at: usize, row: WindowRow) {
        self.saved_on_leave.retain(|s| !same_key(&s.key, &row.key));
        self.rows.replace(at, row);
    }

    /// The refresh after an action read the row at `at`, which a move saved: the block holds it as read now.
    pub fn saved_row_read_again(&mut self, at: usize, stored: Vec<Value>, shown: Vec<Value>) {
        self.hold_saved(at, stored, shown);
        let key = &self.rows[at].key;
        if let Some(saved) = self.saved_on_leave.iter_mut().find(|s| same_key(&s.key, key)) {
            saved.read_again = true;
        }
    }

    /// Whether the refresh after an action read every row again that a move saved, also when none is held any more.
    pub fn every_saved_row_read_again(&self) -> bool {
        self.saved_on_leave.iter().all(|s| s.read_again)
    }

    /// The row at `at` goes back to what the client held before a move saved it: a move that lands on it compares it with the
    /// stored row, as for any row held.
    pub fn forget_save(&mut self, at: usize) {
        let key = &self.rows[at].key;
        let Some(i) = self.saved_on_leave.iter().position(|s| same_key(&s.key, key)) else {
            return;
        };
        let saved = self.saved_on_leave.remove(i);
        let row = &mut self.rows[at];
        row.stored = saved.stored;
        row.shown = saved.shown;
    }

    /// A read replaces what the row at `at` shows.
    pub fn row_read(&mut self, at: usize, shown: Vec<Value>) {
        let row = &mut self.rows[at];
        row.shown = shown;
        let key = row.key.clone();
        self.saved_on_leave.retain(|s| !same_key(&s.key, &key));
    }

    /// Drops every row. What the reads showed about the view stays as it is.
    pub fn clear(&mut self) {
        self.rows.clear();
        self.above_unread = false;
        self.saved_on_leave.clear();
        self.order_read_again = false;
    }

    /// Whether no row is held and no read showed anything about the view.
    pub(super) fn is_untouched(&self) -> bool {
        self.rows.is_empty() && !self.from_start && !self.eof && !self.whole && !self.read_to_end && !self.above_unread
    }

    /// New rows are read: `eof` no longer says anything about them.
    pub fn forget_eof(&mut self) {
        self.end_shown |= self.eof;
        self.eof = false;
        self.end_left_open = false;
    }

    /// The page opens, also once more on the same page variable: no read has shown an end yet (corpus PR 3115, "LT ORF
    /// Tests": `Saved55S_Kept`).
    pub fn forget_end(&mut self) {
        self.eof = false;
        self.end_shown = false;
        self.end_left_open = false;
    }

    /// Some read of this page showed the end of the view it had then.
    pub fn end_was_shown(&self) -> bool {
        self.eof || self.end_shown
    }

    /// A fill ran out of rows inside one load.
    pub fn note_short_fill(&mut self) {
        self.end_shown = true;
    }

    /// A load ends. `open`: the view's end is not shown by it. A load past the rows held, after the fill (a GoToKey, a
    /// move onto the last row held) leaves the end open when it is full. The fill of the open leaves it open when a row
    /// follows its last one.
    pub fn note_later_load(&mut self, open: bool) {
        self.end_shown |= !open;
        self.end_left_open = open;
    }

    /// The last row a fill read, when nothing told yet whether the view goes on after it. A fill of exactly one load that
    /// ends with the last row of the view knows the end; a later load does not.
    pub fn last_of_a_full_fill(&self) -> Option<&WindowRow> {
        self.rows
            .last()
            .filter(|_| !self.end_was_shown() && !self.end_left_open)
    }

    /// A read showed the end of the view at the last row held, with every row from the first load on held.
    pub fn mark_end_known(&mut self) {
        self.eof = true;
        self.whole = true;
    }

    /// Drops the last row held (the table no longer has it).
    pub fn pop(&mut self) {
        self.rows.pop();
    }

    /// The last row of the first load. The block holds at least a load (`holds_a_load`).
    pub fn last_of_first_load(&self) -> &WindowRow {
        &self.rows[LOAD - 1]
    }

    /// Drops the row at `idx`, which the table no longer has.
    pub fn drop_gone(&mut self, idx: usize) {
        self.rows.remove(idx);
        self.dropped += 1;
    }

    /// The block holds as many rows as a load reads, or more.
    pub fn holds_a_load(&self) -> bool {
        !self.rows.is_empty() && fills_a_load(self.rows.len() + self.dropped)
    }

    /// The block holds exactly the rows of one load.
    pub fn holds_one_load(&self) -> bool {
        is_a_load(self.rows.len())
    }

    /// The block holds more rows than one load reads.
    pub fn holds_over_a_load(&self) -> bool {
        exceeds_a_load(self.rows.len())
    }

    /// The block holds fewer rows than a load reads, or `Last` or a later read loaded every row of the view.
    pub fn short_or_whole(&self) -> bool {
        !self.holds_a_load() || self.whole
    }

    /// The block starts at the view's first row and holds fewer rows than a load reads.
    pub fn short_from_start(&self) -> bool {
        self.from_start && !self.holds_a_load()
    }

    /// The block is one load from the view's first row, and no read showed the view's end.
    pub fn one_load_from_start(&self) -> bool {
        self.from_start && !self.eof && self.holds_one_load()
    }

    /// The block starts at the view's first row and holds more than one load, or one load with no end seen.
    pub fn a_load_or_more_from_start(&self) -> bool {
        self.from_start && (self.holds_over_a_load() || (self.holds_one_load() && !self.eof))
    }

    /// A move that lands on the row at `idx` loads on: it is the last row held, a load or more is held, and no read showed
    /// the view's end.
    pub fn loads_on_at(&self, idx: usize) -> bool {
        idx + 1 == self.rows.len() && self.holds_a_load() && !self.eof
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn held(n: usize) -> RowBlock {
        let mut block = RowBlock::default();
        block.set_rows(
            (0..n)
                .map(|_| WindowRow {
                    key: Vec::new(),
                    stored: Vec::new(),
                    shown: Vec::new(),
                })
                .collect(),
        );
        block
    }

    #[test]
    fn the_questions_around_one_load() {
        let answers = |n: usize| (fills_a_load(n), is_a_load(n), exceeds_a_load(n));
        assert_eq!(answers(19), (false, false, false));
        assert_eq!(answers(20), (true, true, false));
        assert_eq!(answers(21), (true, false, true));
        assert!(held(21).loads_on_at(20));
        assert!(!held(19).loads_on_at(18));
    }

    #[test]
    fn a_load_at_the_last_row_held() {
        assert!(LoadRows::ALoad.reads_on(19));
        assert!(!LoadRows::ALoad.reads_on(20));
        assert!(LoadRows::ToEnd.reads_on(180));
        assert!(LoadRows::ALoad.shows_the_end(1));
        assert!(!LoadRows::ALoad.shows_the_end(20));
        assert!(LoadRows::ToEnd.shows_the_end(20));
        let mut block = held(20);
        assert!(block.loads_on_at(19));
        block.mark_end_known();
        assert!(!block.loads_on_at(19));
        assert!(block.short_or_whole());
    }

    /// Cells of PR 12616: a GoToKey that reads rows 41 to 60 of 60 leaves the end open (S07), one that reads the one row
    /// after a full load shows it, also for a later GoToKey (`Rn.H100-5.K.100`).
    #[test]
    fn a_full_later_load_leaves_the_end_open() {
        let mut block = held(20);
        assert!(block.last_of_a_full_fill().is_some());
        block.note_later_load(true);
        assert!(block.last_of_a_full_fill().is_none() && !block.end_was_shown());
        block.note_later_load(false);
        block.forget_eof();
        assert!(block.end_was_shown());
    }

    #[test]
    fn new_rows_keep_what_the_reads_showed() {
        let mut block = held(2);
        assert!(!block.short_from_start());
        block.from_start = true;
        block.set_rows(Vec::new());
        assert!(block.short_from_start());
        assert!(!block.is_untouched());
    }
}
