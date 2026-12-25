//! The rows the client holds of a list's view (`PageState::window`) and every question about how the client loaded them.
//! Entry point: `RowBlock`. The load size constant is private here; most questions about it are asked by name. Callers that
//! still compute with one fixed load take `load_size()`: the open and arrival reads (`rows.rs`), GoToKey (`gotokey_find.rs`),
//! the reads past the window (`long_view.rs`), a list's refresh and refill and a part's own reads (`list_refresh.rs`,
//! `refill.rs`, `parts.rs`, `part_host_update.rs`, `part_find_again_at_open.rs`, `part_tree_typed.rs`) and the walk of
//! `actions.rs`.
//!
//! The load is 20 rows: the corpus pins it only between 20 and 24 (the file header of corpus:"AFT Expression Timing Tests":
//! a failing row 20 of 120 fails the open, row 30 does not, and a move to row 120 loads again).

use super::{Value, Window, WindowRow};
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

/// What the client remembers of the reads around the row an action left.
pub struct AroundRow {
    /// The key of the row read last; `None` after a load that brought no row.
    pub read_last: Option<Vec<Value>>,
}

/// Whether an action ended on a row the client did not hold before it.
#[derive(Clone, Copy, Default, PartialEq, Eq, Debug)]
pub enum NotHeldRow {
    #[default]
    None,
    /// The action put Rec on it.
    PutByAction,
    /// The list stood on it before the action: a row the test made with New.
    StoodOn,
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
    /// The rows are those the client read around the row an action left (`held_around_row.rs`): the view may go on before
    /// the first one, `from_start` says whether it does not.
    pub around_row: Option<AroundRow>,
    /// `Last` ran over exactly one load, where nothing pins it (`last_walks_to_end`): a later step refuses once one of these
    /// rows is gone (`held_position`). It lives as long as the rows.
    pub last_over_one_load: bool,
    /// The stamp of the table and the number of rows held when the table last had every one of them (`held_rows_alive`).
    pub alive_at: Option<(u64, usize)>,
    /// Rows a move dropped because the table no longer has them: a load they were part of stays read.
    dropped: usize,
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
        self.around_row = None;
        self.last_over_one_load = false;
        self.alive_at = None;
        self.dropped = 0;
    }

    /// Whether no row is held and no read showed anything about the view.
    pub(super) fn is_untouched(&self) -> bool {
        self.rows.is_empty() && !self.from_start && !self.eof && !self.whole && !self.read_to_end
    }

    /// A read showed the end of the view at the last row held, with every row from the first load on held.
    pub fn mark_end_known(&mut self) {
        self.eof = true;
        self.whole = self.around_row.is_none() || self.from_start;
    }

    /// Takes rows read before the first one held, nearest first.
    pub fn hold_before(&mut self, mut rows: Vec<WindowRow>) {
        rows.reverse();
        rows.append(&mut self.rows.take());
        self.rows = rows.into();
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

    /// The block is one or more whole loads from the view's first row, none of its rows dropped, and no read showed the
    /// view's end.
    pub fn whole_loads_from_start(&self) -> bool {
        self.from_start && !self.eof && self.dropped == 0 && !self.rows.is_empty() && self.rows.len() % LOAD == 0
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
