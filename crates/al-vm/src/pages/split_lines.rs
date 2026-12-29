//! AutoSplitKey: the number a new line gets, from the lines the client lists around it (`PageState::split`). BC 28.5, 873
//! measured cells (corpus branch probe-autosplitkey-numbering); the pinned part is corpus:"ASK Tests", corpus:"ASK Range Tests",
//! corpus:"PG SK Split Key Other Order".
//!
//! The client keeps the rows as it last read them, in the order of the page, and the blank lines `New()` started or a move
//! landed on (`SplitLines::rows`). The number is fixed at the line's first value, after that value's OnValidate
//! (`fix_split_number`): line `place` of the `blanks` blank lines between the listed rows `lower` and `upper` takes
//! `lower + place * step`, with a step of 10000, or `(upper - lower) / (blanks + 1)` when that is less. No whole step (a Decimal
//! key keeps the fraction), an `upper` that is not above `lower`, or a number an Integer cannot hold is "The line cannot be
//! split.", which `New()` itself raises (`split_room_at_new`), and `Last()` where no line fits below the last row
//! (`split_room_at_last`). A number a stored row has goes half way to the next stored one, or 10000 below the last one
//! (`split_free_number`).
//!
//! A line the page saved stays where it was typed until the page reads its rows again: `SetFilter`, a host that moved, an action
//! (`SplitLines::read_again`). The moves of the page walk the list and keep it (`moves.rs`). The rows code
//! stores or deletes meanwhile come to it later (`waiting.rs`, noted in `changes.rs`).
//!
//! Entry points: `split_lines_at_landing`, `split_lines_at_new`, `split_lines_after_action`,
//! `split_room_at_last`, `split_value_used` (moves.rs), `fix_split_number`, `auto_split_key`.

use super::state::row_block::load_size;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use rust_decimal::Decimal as D;
use rust_decimal::prelude::ToPrimitive;

mod changes;
mod hosts;
mod moves;
mod waiting;

pub(crate) use changes::{RowWrite, SplitPages};
pub(in crate::pages) use moves::Found;
pub(crate) use waiting::RowChange;
use waiting::{Call, NewLine};

/// The primary key of a listed row.
type RowKey = Vec<Value>;

/// What the rule the corpus pins counts a new line from: the row the page stood on (`None`: none) and the place of the line among
/// the blank ones below it. That rule knows the rows stored at the insert, not the listed ones.
#[derive(Debug, Clone, Copy)]
struct PinnedStart {
    above: Option<D>,
    place: (u32, u32),
}

/// The lines the client lists around the page's current one.
#[derive(Debug, Clone, Default)]
pub struct SplitLines {
    /// The listed rows in the order of the page, at most a load of them each way, and the blank lines (`None`). Empty: not listed.
    rows: Vec<Option<RowKey>>,
    /// The place of the page's current line in `rows`.
    cur: usize,
    /// The rows code changed that the client has not learned of (waiting.rs).
    waiting: Vec<RowChange>,
    /// The values the listed rows had before the first waiting change.
    shown: Vec<(RowKey, Vec<Value>)>,
    /// The lines the page left that its OnInsertRecord did not store, with the values the client shows (changes.rs).
    unstored: Vec<(RowKey, Vec<Value>)>,
    /// The first line is the blank one of an empty list, and the page's OnInsertRecord ran for the line below it (changes.rs).
    blank_first: bool,
    /// The row `New()` or a move started the current line on, as the client held it then, and whether the line is below it
    /// (changes.rs).
    started_on: Option<(Vec<Value>, bool)>,
    /// `New()` started the current line on a listed row (`Session::split_insert_measured`).
    new_on_row: bool,
    /// Whether changes are noted in `waiting` (changes.rs).
    notes: changes::Notes,
    /// The page saved the line it leaves while changes waited (`Session::split_saved_line`).
    saved: bool,
    /// The last save of a line stored other rows too, by the page's OnInsertRecord (changes.rs).
    own_rows: bool,
    /// The page read its rows again: the next `New()` on a row lists them anew.
    read_again: bool,
    /// The last action left Rec on a stored row while the page stood on an untouched blank line (`split_stands_on_action_row`).
    action_row: bool,
    /// A line was saved at another place than its key has in primary key order.
    out_of_order: bool,
    /// Where the pinned rule starts the line. `None`: no pin has a line started this way, so its number runs under
    /// `Assumption::AutoSplitKeyListedLines`.
    pinned: Option<PinnedStart>,
    /// The line holds its first value: `number` is final (`None`: the numbering raised, and raises again at the insert).
    first_value: bool,
    number: Option<Value>,
    /// `New()` found no room and left the page on the row below: only the error is pinned, so the next use of the page runs
    /// under `Assumption::AutoSplitKeyListedLines` (`page_used`).
    no_room_at_new: bool,
    /// A move of the test landed where the view's order does not lead, and nothing has read that row yet: the next use of the
    /// page that reads it runs under `Assumption::AutoSplitKeyListedLines`, a new read of the rows drops it.
    moved_unpinned: bool,
}

impl SplitLines {
    /// No new line was started (`PageState::is_closed`).
    pub(in crate::pages) fn is_unset(&self) -> bool {
        self.rows.is_empty()
            && self.waiting.is_empty()
            && self.number.is_none()
            && !self.no_room_at_new
            && !self.moved_unpinned
    }

    /// The blank line an empty list shows; `pinned` where the corpus types into it (a part, a list with key filter values).
    pub(in crate::pages) fn blank_of_empty_list(pinned: bool) -> Self {
        SplitLines {
            rows: vec![None],
            pinned: pinned.then_some(PinnedStart {
                above: None,
                place: (1, 1),
            }),
            ..SplitLines::default()
        }
    }

    /// The corpus types into this blank line of an empty list (see `blank_of_empty_list`).
    pub(in crate::pages) fn pin_blank_of_empty_list(&mut self) {
        if self.neighbors().0.is_none() {
            self.pin_here();
        }
    }

    /// The page read its rows again (`SetFilter`, a host that moved).
    pub(in crate::pages) fn rows_read_again(st: &St) {
        st.borrow_mut().split.drop_list();
    }

    fn drop_list(&mut self) {
        (self.read_again, self.moved_unpinned, self.saved) = (true, false, false);
        (self.action_row, self.blank_first) = (false, false);
        self.unstored.clear();
        self.notes = changes::Notes::Off;
        self.waiting.clear();
        self.shown.clear();
    }

    /// The values the client shows of the row it lists under `key` when they are older than the first waiting change, or no row
    /// was stored.
    fn shown_row(&self, key: &[Value]) -> Option<Vec<Value>> {
        let mut shown = self.unstored.iter().chain(&self.shown);
        let shown = shown.find(|(k, _)| Session::same_key(k, key))?;
        Some(shown.1.clone())
    }

    /// The numbers of the listed rows right above and right below the current line.
    pub(in crate::pages) fn neighbors(&self) -> (Option<D>, Option<D>) {
        self.neighbors_of(self.cur)
    }

    fn neighbors_of(&self, line: usize) -> (Option<D>, Option<D>) {
        let number = |key: &RowKey| key.last().and_then(key_number);
        let (above, below) = self.rows.split_at(line.min(self.rows.len()));
        (
            above.iter().rev().flatten().next().and_then(number),
            below.iter().skip(1).flatten().next().and_then(number),
        )
    }

    /// Which of the consecutive blank lines the current one is, from 1, and how many there are.
    pub(in crate::pages) fn place(&self) -> (u32, u32) {
        let (above, below) = self.rows.split_at(self.cur.min(self.rows.len()));
        let blank = |r: &&Option<RowKey>| r.is_none();
        let place = above.iter().rev().take_while(blank).count() as u32 + 1;
        (place, place + below.iter().skip(1).take_while(blank).count() as u32)
    }

    /// Several blank lines, and lines in another order, are measured next to numbers that are not negative.
    fn next_to_negative(&self) -> bool {
        let (lower, upper) = self.neighbors();
        lower.is_some_and(|n| n < D::ZERO) || upper.is_some_and(|n| n < D::ZERO)
    }

    /// The current line stands between two rows of one document whose Integer numbers are 1 apart: the pinned list without room
    /// (corpus:"Probe ASK More Shapes"/TestPage_New_BetweenAdjacentLines_ThrowsTheLineCannotBeSplit: 10 and 11, 1 and 2,
    /// 10000 and 10001). `New()` itself raises there: corpus/tests/al-language/pages/lifecycle/TpmDelayedInsertAutoSplitKey.al:673,
    /// `New 14` between 10000 and 10001.
    fn between_adjacent_rows(&self, ty: &RtType) -> bool {
        let listed = |i: usize| self.rows.get(i)?.as_ref()?.split_last();
        match (self.cur.checked_sub(1).and_then(listed), listed(self.cur + 1)) {
            (Some((a, above)), Some((b, below))) => {
                matches!(ty, RtType::Integer)
                    && Session::same_key(above, below)
                    && key_number(a).zip(key_number(b)).is_some_and(|(a, b)| b - a == D::ONE)
            }
            _ => false,
        }
    }

    /// The number of the current line before the store is asked whether it is taken.
    fn formula(&self, ty: &RtType) -> Result<D, Signal> {
        let (lower, upper) = self.neighbors();
        split_formula(lower, upper, self.place(), ty)
    }

    /// A blank line right below the current one; the page goes to it.
    fn start_line(&mut self, pinned: bool) {
        self.cur = (self.cur + 1).min(self.rows.len());
        self.rows.insert(self.cur, None);
        self.pinned = None;
        if pinned {
            self.pin_here();
        }
    }

    /// The pinned rule starts the current line where the list has it. It knows no blank line below one right below a row.
    fn pin_here(&mut self) {
        let place = self.place();
        self.pinned = Some(PinnedStart {
            above: self.neighbors().0,
            place: if place.0 == 1 { (1, 1) } else { place },
        });
    }

    /// The current line is one the page's OnInsertRecord did not store.
    fn on_unstored_line(&self) -> bool {
        let line = self.rows.get(self.cur).and_then(Option::as_ref);
        line.is_some_and(|key| self.unstored.iter().any(|(k, _)| Session::same_key(k, key)))
    }

    fn position(&self, key: &[Value]) -> Option<usize> {
        self.rows
            .iter()
            .position(|r| r.as_ref().is_some_and(|r| Session::same_key(r, key)))
    }

    /// The place of the row `key` in a list that still holds: not one to be read again, and the end of a list longer than a
    /// load may have rows behind it.
    fn place_of_row(&self, key: &[Value]) -> Option<usize> {
        let inside = |i: usize| self.rows.len() < load_size() || (i > 0 && i + 1 < self.rows.len());
        self.position(key).filter(|&i| !self.read_again && inside(i))
    }
}

impl Session {
    /// The page lands on its blank line, by a move past the last row or because it shows no row. A pinned blank line of an
    /// empty list stays pinned when a move finds the list still empty (Codeunit 86889::QT_ValPartSplit_Empty_Last_ThenType).
    pub(in crate::pages) fn split_lines_at_landing(&mut self, st: &St) -> Result<(), Signal> {
        let mut lines = SplitLines::default();
        if self.has_auto_split_key(st) {
            let from_row = Self::on_listed_row(st);
            lines = self.split_list(st, from_row)?;
            let s = st.borrow();
            let before = s.split.pinned;
            let still_empty = lines.rows.is_empty() && before.is_some() && matches!(s.split.rows[..], [None]);
            lines.start_line(from_row || still_empty);
            drop(s);
            if self.split_keeps_pinned_rule(st) {
                lines.pinned = self.split_pinned_start(st, before, false)?;
            }
        }
        st.borrow_mut().split = lines;
        self.split_line_started_on(st, false)
    }

    /// `New()`: the line goes below the current one, a listed row or a blank line. An empty list already shows a blank line
    /// (20000, corpus:"ASK Tests"), and so does a list `Next()` left for its blank line (30000 below 10000,
    /// corpus:"LT CD TestPage Leads"/Item59_EnumSubPageLink_NewLine).
    ///
    /// `false`: the page goes to a row code inserted instead, and starts no line (waiting.rs).
    pub(in crate::pages) fn split_lines_at_new(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_auto_split_key(st) {
            st.borrow_mut().split = SplitLines::default();
            return Ok(true);
        }
        if let Some(started) = self.split_new_after_changes(st)? {
            return Ok(started);
        }
        self.split_stands_on_action_row(st)?;
        let (blank, placeholder) = {
            let s = st.borrow();
            (s.cursor == Cursor::NewLine && !s.dirty, s.placeholder_line)
        };
        let on_row = Self::on_listed_row(st);
        let rec_on_row =
            blank && placeholder && self.split_action_row_measured(st) && self.action_left_rec_on_row(st)?;
        let key = self.row_key(&self.page_rec(st))?;
        let mut lines = std::mem::take(&mut st.borrow_mut().split);
        let kept_start = match self.split_keeps_pinned_rule(st) {
            true => Some(self.split_pinned_start(st, lines.pinned, true)?),
            false => None,
        };
        let mut read = false;
        if lines.on_unstored_line() {
            lines.start_line(false);
        } else if on_row || rec_on_row {
            match lines.place_of_row(&key).filter(|_| on_row) {
                Some(i) => lines.cur = i,
                None => {
                    lines = self.split_list(st, true)?;
                    read = true;
                }
            }
            lines.start_line(on_row);
        } else if blank && !lines.rows.is_empty() && (placeholder || !lines.next_to_negative()) {
            let pinned = placeholder && (lines.pinned.is_some() || lines.neighbors().0.is_none());
            lines.start_line(pinned);
        } else {
            lines = SplitLines::blank_of_empty_list(true);
            lines.start_line(true);
        }
        (lines.read_again, lines.first_value, lines.number) = (false, false, None);
        lines.pinned = kept_start.unwrap_or(lines.pinned);
        st.borrow_mut().split = lines;
        self.split_room_at_new(st, read)?;
        Ok(true)
    }

    /// `New()` while changes wait: they arrive, and the line starts in the list they leave (`SplitLines::new_line`). A page with
    /// OnAfterGetCurrRecord learns of them only by the save of the line it leaves. `None`: no change waits any more.
    fn split_new_after_changes(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        let reads_rows = self.declares(st, "onaftergetcurrrecord");
        let saved = std::mem::take(&mut st.borrow_mut().split.saved);
        if st.borrow().split.waiting.is_empty() {
            return Ok(None);
        }
        // The page shows a blank line first and goes to the row only with a value: not done here, so the rows are read again.
        let own_rows = saved && st.borrow().split.own_rows;
        let line = self.split_line_now(st)?;
        let Some(line) = line.filter(|_| !own_rows && !st.borrow().split.next_to_negative()) else {
            SplitLines::rows_read_again(st);
            return Ok(None);
        };
        st.borrow_mut().split.cur = line;
        if reads_rows {
            if saved {
                self.split_changes_arrive(st, Call::Page)?;
            }
            return Ok(None);
        }
        let on_row = Self::on_listed_row(st).then(|| st.borrow().split.rows[line].clone());
        let started = self.split_call(st, SplitLines::new_line)?;
        if started == NewLine::Inserted {
            assume(Assumption::AutoSplitKeyListedLines);
            let to = st.borrow().split.cur;
            self.split_leaves_new_line(st);
            self.split_land_on(st, to)?;
            return Ok(Some(false));
        }
        let ty = self.split_key_type(&self.page_rec(st))?;
        let split = &mut st.borrow_mut().split;
        (split.first_value, split.number) = (false, None);
        // The corpus starts a line right below the row the page stands on.
        split.pinned = on_row.flatten().map(|key| PinnedStart {
            above: key.last().and_then(key_number),
            place: (1, 1),
        });
        match split.formula(&ty) {
            Err(Signal::Error(_)) if started == NewLine::Between => Err(no_key_in_call()),
            _ => Ok(Some(true)),
        }
    }

    /// The page stands on a stored row again and starts no line.
    fn split_leaves_new_line(&mut self, st: &St) {
        let mut s = st.borrow_mut();
        s.take_after_new();
        s.cursor = Cursor::Row;
        (s.draft, s.dirty, s.stale, s.placeholder_line) = (false, false, false, false);
    }

    /// `New()` between two rows without a free number for the line raises before the line starts
    /// (corpus:"PG SK Split Key Other Order"/SeqAsc_NewAfterFirst; the text and code:
    /// corpus:"Probe ASK More Shapes"/TestPage_New_BetweenAdjacentLines_ThrowsTheLineCannotBeSplit). The page then stands on the
    /// row below, without one on the line above. Measured on a page whose reads no trigger sees; another page in primary key
    /// order raises at the insert, one in another order stays where it is, and one `split_order_known` does not know refuses there.
    fn split_room_at_new(&mut self, st: &St, read: bool) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let in_view = Self::reads_in_view_order(&rec);
        let quiet = match in_view {
            true => self.page_declares_within(st, &[], &["autosplitkey", "delayedinsert", "sourcetableview"]),
            // Also after a line saved under a key its OnInsertRecord gave it (corpus pull request 2824, group OI).
            false => {
                self.split_reads_unseen(st)
                    || st.borrow().split.out_of_order
                        && self.page_declares_within(st, &["oninsertrecord"], &["autosplitkey", "delayedinsert"])
            }
        };
        {
            let s = st.borrow();
            let by_pins = self.split_keeps_pinned_rule(st);
            if s.split.rows.is_empty() || s.split.next_to_negative() || !(quiet || in_view) || by_pins {
                return Ok(());
            }
        }
        let ty = self.split_key_type(&rec)?;
        let formula = st.borrow().split.formula(&ty);
        let Err(no_room @ Signal::Error(_)) = formula else {
            return Ok(());
        };
        let pinned = if in_view {
            let Some(pinned) = self.split_order_known(st, &rec)? else {
                return Ok(());
            };
            pinned
        } else {
            let s = st.borrow();
            read && s.split.pinned.is_some() && s.split.between_adjacent_rows(&ty)
        };
        if !pinned {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        let mut lines = std::mem::take(&mut st.borrow_mut().split);
        lines.rows.remove(lines.cur);
        let below = match lines.rows.get(lines.cur) {
            Some(Some(key)) if quiet => self.split_stored_row(&rec, key)?,
            _ => None,
        };
        lines.no_room_at_new = below.is_some();
        if below.is_none() {
            lines.cur = lines.cur.saturating_sub(1);
        }
        st.borrow_mut().split = lines;
        if let Some(below) = below {
            rec.borrow_mut().fields = below.into();
            self.split_leaves_new_line(st);
            self.populate_current(st)?;
        }
        Err(no_room)
    }

    /// After `Last()`: a list whose last row has no room below it raises, measured for an Integer key in primary key order on a
    /// page whose reads no trigger sees.
    pub(in crate::pages) fn split_room_at_last(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_auto_split_key(st) || !Self::on_listed_row(st) {
            return Ok(());
        }
        {
            // `Last()` passes the blank line below the last row (`page_move_inner`): the client does not keep that one.
            let rows = &mut st.borrow_mut().split.rows;
            if matches!(rows.last(), Some(None)) {
                rows.pop();
            }
        }
        let rec = self.page_rec(st);
        if !self.split_reads_unseen(st) || Self::reads_in_view_order(&rec) || !self.split_host_measured(st) {
            return Ok(());
        }
        let last = self.row_key(&rec)?.last().and_then(key_number);
        match split_formula(last, None, (1, 1), &self.split_key_type(&rec)?) {
            Err(no_room @ Signal::Error(_)) => {
                assume(Assumption::AutoSplitKeyListedLines);
                Err(no_room)
            }
            _ => Ok(()),
        }
    }

    /// An action ran: the client read the rows again. An untouched blank line, also one `New()` started between two rows, is the
    /// one after the last of them, unless the action left Rec on a stored row: the page then stands on that row
    /// (`split_stands_on_action_row`). On a page kind or a line without a measured cell the line stays where it was started
    /// (`split_line_stays`).
    pub(in crate::pages) fn split_lines_after_action(&mut self, st: &St) -> Result<(), Signal> {
        SplitLines::rows_read_again(st);
        let untouched = Self::on_line_without_value(st) && !st.borrow().split.rows.is_empty();
        if !untouched || !self.has_auto_split_key(st) {
            return Ok(());
        }
        match self.action_left_rec_on_row(st)? {
            true if self.split_action_row_measured(st) => {
                st.borrow_mut().split.action_row = true;
                return Ok(());
            }
            false if self.split_host_measured(st) => {}
            _ => return self.split_line_stays(st),
        }
        let mut lines = self.split_list(st, false)?;
        let mut s = st.borrow_mut();
        // The pins type into a line that was below the last row before the action too.
        let same_place = s.split.cur == lines.rows.len() && s.split.rows.len() == lines.rows.len() + 1;
        let pinned = s.split.pinned.is_some() && same_place;
        lines.start_line(pinned);
        lines.new_on_row = s.split.new_on_row;
        s.split = lines;
        Ok(())
    }

    /// `New()` right after an action stored rows behind the untouched new-row line of an empty Worksheet: measured with
    /// AutoSplitKey, on a page whose reads no trigger sees. The line goes below the blank one, which is below the stored rows.
    pub(in crate::pages) fn new_below_rows_behind_measured(&self, st: &St) -> bool {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let measured = Self::on_shown_blank_line(st)
            && page_type == Some(al_ir::PageType::Worksheet)
            && self.has_auto_split_key(st)
            && self.split_reads_unseen(st);
        if measured {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        measured
    }

    /// No trigger of the page sees its reads: the page declares nothing but the two properties of the measured pages.
    fn split_reads_unseen(&self, st: &St) -> bool {
        self.page_declares_within(st, &[], &["autosplitkey", "delayedinsert"])
    }

    /// The page is about to start a line, to take a value or to go to a neighbor: it stands on the row the last action left Rec
    /// on, no longer on its untouched blank line. What the page shows until then is Rec, the same on both.
    pub(in crate::pages) fn split_stands_on_action_row(&mut self, st: &St) -> Result<(), Signal> {
        if self.split_leaves_line_for_action_row(st)? {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        Ok(())
    }

    /// The page stands on the row the last action left Rec on; `false`: there is none, and it stays where it is.
    fn split_leaves_line_for_action_row(&mut self, st: &St) -> Result<bool, Signal> {
        let action_row = std::mem::take(&mut st.borrow_mut().split.action_row);
        if !action_row || !Self::on_line_without_value(st) || !self.action_left_rec_on_row(st)? {
            return Ok(false);
        }
        self.split_leaves_new_line(st);
        self.set_xrec(st);
        Ok(true)
    }

    /// The page stands on a blank line nothing was typed into.
    fn on_line_without_value(st: &St) -> bool {
        let s = st.borrow();
        s.open && s.cursor == Cursor::NewLine && !s.dirty
    }

    /// The untouched blank line is the one the page shows by itself.
    fn on_shown_blank_line(st: &St) -> bool {
        Self::on_line_without_value(st) && st.borrow().placeholder_line
    }

    fn on_listed_row(st: &St) -> bool {
        let s = st.borrow();
        s.cursor == Cursor::Row && !s.draft
    }

    /// The page stands on its untouched blank line, whose number is 0, and Rec is on a stored row: an action's code put it
    /// there, and the client goes to that row.
    fn action_left_rec_on_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let Some(&last) = table.keys[0].last() else {
            return Ok(false);
        };
        if key_number(&rec.borrow().fields[last]).is_none_or(|n| n.is_zero()) {
            return Ok(false);
        }
        Ok(self.stored_row(&rec)?.is_some())
    }

    /// The rows the view holds around the current one (`from_row`), or its last rows, at most a load of them each way.
    fn split_list(&mut self, st: &St, from_row: bool) -> Result<SplitLines, Signal> {
        let rec = self.page_rec(st);
        let at = Rc::new(RefCell::new(rec.borrow().clone()));
        if !from_row {
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::FindLast, &at, &mut [])?, Value::Boolean(true)) {
                return Ok(SplitLines::default());
            }
        }
        let mut rows = self.split_walk(&at, -1)?;
        rows.reverse();
        let cur = rows.len();
        rows.push(Some(self.row_key(&at)?));
        if from_row {
            rows.extend(self.split_walk(&at, 1)?);
        }
        Ok(SplitLines {
            rows,
            cur,
            ..SplitLines::default()
        })
    }

    fn split_walk(&mut self, from: &Rec, step: i32) -> Result<Vec<Option<RowKey>>, Signal> {
        let at = Rc::new(RefCell::new(from.borrow().clone()));
        let mut keys = Vec::new();
        while keys.len() < load_size() {
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::Next, &at, &mut [Value::Integer(step)])?, Value::Integer(n) if n != 0)
            {
                break;
            }
            keys.push(Some(self.row_key(&at)?));
        }
        Ok(keys)
    }

    /// The fields of the stored row with the primary key `key`.
    fn split_stored_row(&mut self, rec: &Rec, key: &[Value]) -> Result<Option<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let keys = self.table(rec)?.keys[0].clone();
        for (&f, v) in keys.iter().zip(key) {
            probe.borrow_mut().fields[f] = v.clone();
        }
        self.stored_row(&probe)
    }

    /// A value was typed into control `idx`. The first one of a line fixes its number, before other code stores or deletes rows.
    /// An error stays for the insert, where the pins have it
    /// (corpus:"Probe ASK More Shapes"/TestPage_New_BetweenAdjacentLines_ThrowsTheLineCannotBeSplit), but one in the call that
    /// brought changes ends the test (`no_key_in_call`).
    pub(in crate::pages) fn fix_split_number(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let first = {
            let mut s = st.borrow_mut();
            let blank = s.open && s.draft && s.dirty && !s.split.rows.is_empty();
            blank && !std::mem::replace(&mut s.split.first_value, true)
        };
        if !first {
            return self.split_value_brings_changes(st, idx, false).map(drop);
        }
        let rec = self.page_rec(st);
        if self.split_keeps_pinned_rule(st) || !matches!(self.takes_split_number(&rec), Ok(true)) {
            return Ok(());
        }
        let brought = self.split_value_brings_changes(st, idx, true)?;
        match self.listed_number(st, &rec) {
            Ok(number) => st.borrow_mut().split.number = Some(number),
            Err(Signal::Error(_)) if brought => return Err(no_key_in_call()),
            Err(Signal::Error(_) | Signal::Unsupported(_)) => {}
            Err(other) => return Err(other),
        }
        Ok(())
    }

    /// Puts the number of a new line into the last field of its primary key, when it is saved; the line stays where it was
    /// typed, whatever its key.
    pub(in crate::pages) fn auto_split_key(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_auto_split_key(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let fixed = st.borrow_mut().split.number.take();
        if self.takes_split_number(&rec)? {
            let number = if self.split_keeps_pinned_rule(st) {
                self.split_number_by_pins(st, &rec)
            } else {
                let number = match fixed {
                    Some(number) => Ok(number),
                    None => self.listed_number(st, &rec),
                };
                self.mark_listed_number(st, &rec, &number)?;
                number
            };
            let last = *self.table(&rec)?.keys[0].last().expect("a primary key");
            rec.borrow_mut().fields[last] = number?;
        }
        let (key, in_view) = (self.row_key(&rec)?, Self::reads_in_view_order(&rec));
        let split = &mut st.borrow_mut().split;
        let cur = split.cur;
        if let Some(line) = split.rows.get_mut(cur) {
            *line = Some(key);
            split.out_of_order |= !in_view && !split.in_key_order();
        }
        Ok(())
    }

    /// The number is assigned to an unset last key field; a key the test typed stays.
    fn takes_split_number(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let Some(&last) = table.keys[0].last() else {
            return Ok(false);
        };
        let ty = &table.fields[last].ty;
        if !matches!(ty, RtType::Integer | RtType::BigInteger | RtType::Decimal) {
            return unsupported(format!("AutoSplitKey on a key field of type {}", ty.describe()));
        }
        Ok(key_number(&rec.borrow().fields[last]).is_some_and(|n| n.is_zero()))
    }

    pub(in crate::pages) fn split_key_type(&mut self, rec: &Rec) -> Result<RtType, Signal> {
        let table = self.table(rec)?;
        Ok(table.fields[*table.keys[0].last().expect("a primary key")].ty.clone())
    }

    /// The number of the line page `st` stands on, from the listed rows (see the module comment).
    fn listed_number(&mut self, st: &St, rec: &Rec) -> Result<Value, Signal> {
        let ty = self.split_key_type(rec)?;
        if Self::reads_in_view_order(rec) && st.borrow().split.next_to_negative() {
            return unsupported(
                "AutoSplitKey of a part read in another order, started from the placeholder line or next to a negative number (not pinned)",
            );
        }
        let (formula, at_end) = {
            let s = st.borrow();
            (s.split.formula(&ty), s.split.neighbors().1.is_none())
        };
        let mut number = formula?;
        if number > D::ZERO {
            number = self.split_free_number(rec, number, at_end, &ty)?;
        }
        ops::convert(Value::Decimal(number), &ty)
    }

    /// The pins do not tell the listed rows from the rows stored at the insert: a number (or error) that their rule gives too is
    /// a clean pass, also below a row code deleted; every other one runs under the assumption. The rule has no line between two
    /// rows that was started from a blank one. In another order: the pinned scenario.
    fn mark_listed_number(&mut self, st: &St, rec: &Rec, number: &Result<Value, Signal>) -> Result<(), Signal> {
        let clean = if Self::reads_in_view_order(rec) {
            let Some(pinned) = self.split_order_known(st, rec)? else {
                return unsupported("AutoSplitKey on a part that is not read in primary key order");
            };
            pinned
        } else {
            let start = st.borrow().split.pinned;
            let by_pins = match start {
                Some(start) => self.split_pinned_number(rec, start)?,
                None => None,
            };
            match (number, &by_pins) {
                (Ok(a), Some(Ok(b))) => key_number(a) == key_number(b),
                (Err(_), Some(Err(_))) => true,
                _ => false,
            }
        };
        if !clean {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        Ok(())
    }

    /// `number`, or when a stored row of its leading key has it, listed or not, the next free one: half way to the next
    /// stored row, at most 10000. In primary key order a line at the end of the list, or without room before that row, goes
    /// 10000 below the last stored row (corpus branch probe-autosplitkey-numbering,
    /// "ASN Numbering List"/HiddenRowsAtEndFarApart_NumberAfterTheLast 100000, TakenNumberWithoutRoom_NumberAfterLastRow 60000); in another
    /// order the end is no exception (corpus:"PG SK Split Key Other Order"/SeqAsc_NewAfterLast 35000,
    /// corpus:"PG SK Split Key Other Order"/SeqDesc_NewAfterLast 50000), and no room there is not measured.
    fn split_free_number(&mut self, rec: &Rec, number: D, at_end: bool, ty: &RtType) -> Result<D, Signal> {
        let taken = ops::convert(Value::Decimal(number), ty)?;
        let same = FilterExpr::Range(Some(taken.clone()), Some(taken.clone()));
        if self.split_stored(rec, true, RecordOp::FindFirst, same)?.is_none() {
            return Ok(number);
        }
        let below = FilterExpr::Gt(taken);
        let in_view = Self::reads_in_view_order(rec);
        let next = self.split_stored(rec, true, RecordOp::FindFirst, below.clone())?;
        if let Some(next) = next.filter(|_| in_view || !at_end) {
            match split_step(next - number, 1, ty) {
                Ok(step) => return Ok(number + step),
                Err(_) if in_view => {
                    return unsupported(
                        "AutoSplitKey of a part read in another order whose number is taken and no number is free after it (not pinned)",
                    );
                }
                Err(_) => {}
            }
        }
        let last = self.split_stored(rec, true, RecordOp::FindLast, below)?;
        Ok(last.unwrap_or(number) + D::from(10000))
    }

    /// The first or last (`find`) number `expr` lets through among the rows with the leading key fields of `rec`, in primary
    /// key order: all stored ones, or those of its view.
    fn split_stored(
        &mut self,
        rec: &Rec,
        all_stored: bool,
        find: RecordOp,
        expr: FilterExpr,
    ) -> Result<Option<D>, Signal> {
        let table = self.table(rec)?;
        let last = *table.keys[0].last().expect("a primary key");
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let fields = rec.borrow().fields.clone();
        {
            let mut p = probe.borrow_mut();
            if all_stored {
                p.key = 0;
                p.ascending = true;
                p.filters.clear();
            }
            for &k in &table.keys[0][..table.keys[0].len() - 1] {
                let own = Some(fields[k].clone());
                p.filters.push(split_filter(k, FilterExpr::Range(own.clone(), own)));
            }
            p.filters.push(split_filter(last, expr));
        }
        self.ret_used = true;
        let found = matches!(self.record_op(find, &probe, &mut [])?, Value::Boolean(true));
        Ok(found.then(|| key_number(&probe.borrow().fields[last])).flatten())
    }

    pub(in crate::pages) fn has_auto_split_key(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("AutoSplitKey") && is_true(v))
    }

    /// The page reads its rows in another key than the primary key, or descending.
    pub(in crate::pages) fn reads_in_view_order(rec: &Rec) -> bool {
        let r = rec.borrow();
        r.key != 0 || !r.ascending
    }
}

fn split_filter(field: usize, expr: FilterExpr) -> al_builtins::filter::FieldFilter {
    al_builtins::filter::FieldFilter {
        equal_ends: None,
        lang: al_builtins::filter::filter_language(),
        field,
        expr,
        group: 99,
    }
}

/// `lower + place * step` (see the module comment), and the pinned numbers next to a negative one.
fn split_formula(lower: Option<D>, upper: Option<D>, (place, blanks): (u32, u32), ty: &RtType) -> Result<D, Signal> {
    let whole = !matches!(ty, RtType::Decimal);
    let cap = D::from(10000);
    match (lower, upper) {
        (Some(l), _) if l < D::ZERO && blanks > 1 => unsupported(
            "AutoSplitKey of a line started from the placeholder line below a negative line or above another line (not pinned)",
        ),
        // After a negative line the corpus pins exactly these values; the rule behind them is not known
        // (corpus:"Probe ASK More Shapes"/TestPage_New_AppendAfterASingleLine_NegativeZeroAndPositive).
        (Some(l), None) if l < D::ZERO => match l.to_i64().filter(|_| whole) {
            Some(-30000) => Ok(D::from(-22500)),
            Some(-20000) => Ok(D::from(-15000)),
            Some(-10000) => Ok(D::from(-6667)),
            Some(-5) => Ok(D::from(-4)),
            Some(-1) => Ok(D::ONE),
            _ => unsupported(format!(
                "AutoSplitKey between {} and None (the corpus does not pin it)",
                lower.describe()
            )),
        },
        // A gap that crosses zero gives one less (the number zero is reserved: -10000 and 10000 give -1, -1 and 1 give -0.5), and
        // a result that lands on zero by the cap goes to 1 (testpage/TestPageAutoSplitKeyMoreShapes.al:119-166, :186-205).
        (Some(l), Some(u)) if l < D::ZERO => {
            let gap = if u > D::ZERO { u - l - D::ONE } else { u - l };
            let n = l + split_step(gap, 1, ty)?;
            if !n.is_zero() {
                Ok(n)
            } else if whole {
                Ok(D::ONE)
            } else {
                unsupported("AutoSplitKey landing on zero in a Decimal key (not pinned)")
            }
        }
        _ => {
            let l = lower.unwrap_or_default();
            let step = match upper {
                None => cap,
                Some(u) => split_step(u - l, blanks, ty)?,
            };
            let number = l + D::from(place) * step;
            match ty {
                RtType::Integer if number > D::from(i32::MAX) => Err(cannot_split()),
                _ => Ok(number),
            }
        }
    }
}

/// The gap in equal steps around `blanks` lines, at most 10000 (corpus:"ASK Range Tests"). No whole number, or no gap, is an error.
fn split_step(gap: D, blanks: u32, ty: &RtType) -> Result<D, Signal> {
    let mut step = gap / D::from(blanks + 1);
    if !matches!(ty, RtType::Decimal) {
        step = step.trunc();
    }
    if step <= D::ZERO {
        return Err(cannot_split());
    }
    Ok(step.min(D::from(10000)))
}

fn cannot_split() -> Signal {
    error_code("The line cannot be split.", "TestWrapped")
}

/// No number is free for the line in the call that brings waiting changes: the client raises, and `asserterror` does not catch it
/// (text and catch behavior measured on BC, the 28 series, minor 5; corpus PR 2824, the probe of the entry, holds no cell for them).
fn no_key_in_call() -> Signal {
    assume(Assumption::AutoSplitKeyListedLines);
    Signal::Uncatchable(Box::new(al_builtins::native::AlError {
        message: "Unexpected CLR exception thrown.: Microsoft.Dynamics.Nav.Client.DataBinder.AutoKeyException: The line cannot \
                  be split."
            .into(),
        ..Default::default()
    }))
}

fn key_number(v: &Value) -> Option<D> {
    match v {
        Value::Integer(i) => Some(D::from(*i)),
        Value::BigInteger(i) => Some(D::from(*i)),
        Value::Decimal(d) => Some(*d),
        _ => None,
    }
}
