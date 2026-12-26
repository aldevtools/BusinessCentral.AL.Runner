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
//! A line the page saved stays where it was typed until the page reads its rows again: a move (not one along the blank lines,
//! `split_line_beside`), `SetFilter`, a host that moved, an action (`SplitLines::read_again`). `GoToKey` and `GoToRecord` keep
//! the list. A row one `Delete` removed leaves the list, a row of a `DeleteAll` stays in it (`split_row_deleted`).
//!
//! Entry points: `split_lines_at_landing`, `split_lines_at_new`, `split_lines_after_action`, `split_room_at_new`,
//! `split_room_at_last`, `split_page_used`, `split_move_beside`, `fix_split_number`, `auto_split_key`, `split_row_deleted`.

use super::state::row_block::load_size;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use rust_decimal::Decimal as D;
use rust_decimal::prelude::ToPrimitive;

/// The primary key of a listed row.
type RowKey = Vec<Value>;

/// The lines the client lists around the page's current one.
#[derive(Debug, Clone, Default)]
pub struct SplitLines {
    /// The listed rows in the order of the page, at most a load of them each way, and the blank lines (`None`). Empty: not listed.
    rows: Vec<Option<RowKey>>,
    /// The place of the page's current line in `rows`.
    cur: usize,
    /// Rows one `Delete` removed since the client last looked at the store; `true`: also when it stands above the line.
    deleted: Vec<(RowKey, bool)>,
    /// The page read its rows again: the next `New()` on a row lists them anew.
    read_again: bool,
    /// The corpus pins the number of a line started this way. Every other way runs under `Assumption::AutoSplitKeyListedLines`.
    pinned: bool,
    /// The line holds its first value: `number` is final (`None`: the numbering raised, and raises again at the insert).
    first_value: bool,
    number: Option<Value>,
    /// `New()` found no room and left the page on the row below: only the error is pinned, so the next use of the page runs
    /// under `Assumption::AutoSplitKeyListedLines` (`page_used`).
    no_room_at_new: bool,
}

impl SplitLines {
    /// No new line was started (`PageState::is_closed`).
    pub(in crate::pages) fn is_unset(&self) -> bool {
        self.rows.is_empty() && self.number.is_none() && !self.no_room_at_new
    }

    /// The blank line an empty list shows; `pinned` where the corpus types into it (a part, a list with key filter values).
    pub(in crate::pages) fn blank_of_empty_list(pinned: bool) -> Self {
        SplitLines {
            rows: vec![None],
            pinned,
            ..SplitLines::default()
        }
    }

    /// The corpus types into this blank line of an empty list (see `blank_of_empty_list`).
    pub(in crate::pages) fn pin_blank_of_empty_list(&mut self) {
        self.pinned |= self.neighbors().0.is_none();
    }

    /// The page read its rows again (`SetFilter`, a host that moved).
    pub(in crate::pages) fn rows_read_again(st: &St) {
        st.borrow_mut().split.read_again = true;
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
        self.pinned = pinned;
    }

    fn position(&self, key: &[Value]) -> Option<usize> {
        self.rows
            .iter()
            .position(|r| r.as_ref().is_some_and(|r| Session::same_key(r, key)))
    }

    /// The client looks at the store: the rows one `Delete` removed leave the list.
    fn drop_deleted(&mut self) {
        for (key, above_too) in std::mem::take(&mut self.deleted) {
            if let Some(i) = self.position(&key)
                && (above_too || i > self.cur)
            {
                self.rows.remove(i);
                self.cur -= usize::from(i < self.cur);
            }
        }
    }
}

impl Session {
    /// The test calls `method` on page `st`.
    pub(in crate::pages) fn split_page_used(&mut self, st: &St, method: PageMethod) -> Result<(), Signal> {
        let reads_again = match method {
            PageMethod::First | PageMethod::Last => true,
            PageMethod::Next | PageMethod::Previous => self.split_line_beside(st, method)?.is_none(),
            _ => false,
        };
        let split = &mut st.borrow_mut().split;
        if std::mem::take(&mut split.no_room_at_new) {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        split.read_again |= reads_again;
        Ok(())
    }

    /// The place of the line `Previous()` goes to from an untouched blank line, or of the blank line `Next()` goes to from the
    /// row right above it (corpus branch probe-autosplitkey-numbering,
    /// "ASN Numbering List"/NewTwiceThenPreviousValue_FirstBlankLineNumber, NewPreviousNextThenValue_NewLineNumber). Measured between two
    /// listed rows, on a page whose reads no trigger sees; any other move reads the rows again.
    fn split_line_beside(&mut self, st: &St, method: PageMethod) -> Result<Option<usize>, Signal> {
        let from = {
            let s = st.borrow();
            let lines = &s.split;
            if lines.read_again || !lines.rows.iter().any(Option::is_none) {
                return Ok(None);
            }
            match (method, s.cursor) {
                (PageMethod::Previous, Cursor::NewLine) if !s.dirty => Some(lines.cur),
                (PageMethod::Next, Cursor::Row) if !s.draft => None,
                _ => return Ok(None),
            }
        };
        let (blank, to) = match from {
            Some(blank) => (blank, blank.checked_sub(1)),
            None => {
                let key = self.row_key(&self.page_rec(st))?;
                let Some(row) = st.borrow().split.position(&key) else {
                    return Ok(None);
                };
                (row + 1, Some(row + 1))
            }
        };
        let between = {
            let s = st.borrow();
            matches!(s.split.rows.get(blank), Some(None)) && matches!(s.split.neighbors_of(blank), (Some(_), Some(_)))
        };
        let quiet = between && self.split_reads_unseen(st);
        Ok(to.filter(|_| quiet))
    }

    /// `Previous()` and `Next()` along the blank lines the list keeps (`split_line_beside`); `None`: another move.
    pub(in crate::pages) fn split_move_beside(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let Some(to) = self.split_line_beside(st, how)? else {
            return Ok(None);
        };
        let mut lines = st.borrow().split.clone();
        lines.cur = to;
        match &lines.rows[to] {
            Some(key) => {
                let rec = self.page_rec(st);
                let Some(row) = self.split_stored_row(&rec, key)? else {
                    SplitLines::rows_read_again(st);
                    return Ok(None);
                };
                rec.borrow_mut().fields = row.into();
                st.borrow_mut().cursor = Cursor::Row;
                self.arrive(st)?;
            }
            None => {
                self.land_on_new_line(st)?;
                lines.pinned = false;
            }
        }
        st.borrow_mut().split = lines;
        Ok(Some(true))
    }

    /// The page lands on its blank line, by a move past the last row or because it shows no row. A pinned blank line of an
    /// empty list stays pinned when a move finds the list still empty (Codeunit 86889::QT_ValPartSplit_Empty_Last_ThenType).
    pub(in crate::pages) fn split_lines_at_landing(&mut self, st: &St) -> Result<(), Signal> {
        let mut lines = SplitLines::default();
        if self.has_auto_split_key(st) {
            let from_row = Self::on_listed_row(st);
            lines = self.split_list(st, from_row)?;
            let s = st.borrow();
            let still_empty = lines.rows.is_empty() && s.split.pinned && matches!(s.split.rows[..], [None]);
            lines.start_line(from_row || still_empty);
        }
        st.borrow_mut().split = lines;
        Ok(())
    }

    /// `New()`: the line goes below the current one, a listed row or a blank line. An empty list already shows a blank line
    /// (20000, corpus:"ASK Tests"), and so does a list `Next()` left for its blank line (30000 below 10000,
    /// corpus:"LT CD TestPage Leads"/Item59_EnumSubPageLink_NewLine).
    ///
    /// `true`: the list was read for this `New()`.
    pub(in crate::pages) fn split_lines_at_new(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_auto_split_key(st) {
            st.borrow_mut().split = SplitLines::default();
            return Ok(false);
        }
        let (blank, placeholder) = {
            let s = st.borrow();
            (s.cursor == Cursor::NewLine && !s.dirty, s.placeholder_line)
        };
        let on_row = Self::on_listed_row(st);
        let rec_on_row = blank && placeholder && self.action_left_rec_on_row(st)?;
        let key = self.row_key(&self.page_rec(st))?;
        let mut lines = std::mem::take(&mut st.borrow_mut().split);
        lines.drop_deleted();
        let mut read = false;
        if on_row || rec_on_row {
            // The end of a list longer than a load may have rows behind it.
            let inside = |i: usize| lines.rows.len() < load_size() || (i > 0 && i + 1 < lines.rows.len());
            match lines
                .position(&key)
                .filter(|&i| on_row && !lines.read_again && inside(i))
            {
                Some(i) => lines.cur = i,
                None => {
                    lines = self.split_list(st, true)?;
                    read = true;
                }
            }
            lines.start_line(on_row);
            lines.pinned &= lines.place() == (1, 1);
        } else if blank && !lines.rows.is_empty() && (placeholder || !lines.next_to_negative()) {
            let pinned = placeholder && (lines.pinned || lines.neighbors().0.is_none());
            lines.start_line(pinned);
        } else {
            lines = SplitLines::blank_of_empty_list(true);
            lines.start_line(true);
        }
        (lines.read_again, lines.first_value, lines.number) = (false, false, None);
        st.borrow_mut().split = lines;
        Ok(read)
    }

    /// `New()` between two rows without a free number for the line raises before the line starts
    /// (corpus:"PG SK Split Key Other Order"/SeqAsc_NewAfterFirst; the text and code:
    /// corpus:"Probe ASK More Shapes"/TestPage_New_BetweenAdjacentLines_ThrowsTheLineCannotBeSplit). The page then stands on the
    /// row below, without one on the line above. Measured on a page whose reads no trigger sees; another page in primary key
    /// order raises at the insert, one in another order stays where it is, and one `split_order_known` does not know refuses there.
    pub(in crate::pages) fn split_room_at_new(&mut self, st: &St, read: bool) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let in_view = Self::reads_in_view_order(&rec);
        let quiet = match in_view {
            true => self.page_declares_within(st, &[], &["autosplitkey", "delayedinsert", "sourcetableview"]),
            false => self.split_reads_unseen(st),
        };
        {
            let s = st.borrow();
            if s.split.rows.is_empty() || s.split.next_to_negative() || !(quiet || in_view) {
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
            read && s.split.pinned && s.split.between_adjacent_rows(&ty)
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
            {
                let mut s = st.borrow_mut();
                s.take_after_new();
                s.cursor = Cursor::Row;
                (s.draft, s.dirty, s.stale, s.placeholder_line) = (false, false, false, false);
            }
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
        if !self.split_reads_unseen(st) || Self::reads_in_view_order(&rec) {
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

    /// An action ran: the client read the rows again. An untouched blank line is the one after the last of them.
    pub(in crate::pages) fn split_lines_after_action(&mut self, st: &St) -> Result<(), Signal> {
        SplitLines::rows_read_again(st);
        let untouched = Self::on_untouched_blank_line(st) && !st.borrow().split.rows.is_empty();
        if !untouched || !self.has_auto_split_key(st) || self.action_left_rec_on_row(st)? {
            return Ok(());
        }
        let mut lines = self.split_list(st, false)?;
        let mut s = st.borrow_mut();
        let pinned = s.split.pinned && lines.rows.len() + 1 == s.split.rows.len();
        lines.start_line(pinned);
        s.split = lines;
        Ok(())
    }

    /// `New()` right after an action stored rows behind the untouched new-row line of an empty Worksheet: measured with
    /// AutoSplitKey, on a page whose reads no trigger sees. The line goes below the blank one, which is below the stored rows.
    pub(in crate::pages) fn new_below_rows_behind_measured(&self, st: &St) -> bool {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let measured = Self::on_untouched_blank_line(st)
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

    /// The page stands on the blank line it shows by itself, and nothing was typed into it.
    fn on_untouched_blank_line(st: &St) -> bool {
        let s = st.borrow();
        s.open && s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty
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
        let table = rec.borrow().table as usize;
        self.pages
            .split_pages
            .retain(|(_, p)| p.strong_count() > 0 && !p.ptr_eq(&Rc::downgrade(st)));
        self.pages.split_pages.push((table, Rc::downgrade(st)));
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

    /// One `Delete` removed the row `rec` holds. Measured (the reason is not known): on an
    /// Integer key the client no longer lists the row, on a BigInteger key deleted through a RecordRef it does, as after every
    /// `DeleteAll`. Not measured, main's answer: another key keeps the row above the line and loses the one below it.
    pub(crate) fn split_row_deleted(&mut self, t: &al_data::TableDef, rec: &Rec) {
        if self.pages.split_pages.is_empty() || rec.borrow().temporary {
            return;
        }
        let ty = t.keys[0].last().map(|&f| &t.fields[f].ty);
        if self.through_recordref && matches!(ty, Some(RtType::BigInteger)) {
            return;
        }
        let key = t.primary_key(&rec.borrow().fields);
        let table = rec.borrow().table as usize;
        for page in self.pages.split_pages.iter().filter(|(of, _)| *of == table) {
            if let Some(st) = page.1.upgrade() {
                let split = &mut st.borrow_mut().split;
                if split.position(&key).is_some() {
                    split.deleted.push((key.clone(), matches!(ty, Some(RtType::Integer))));
                }
            }
        }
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

    /// The line got its first value: its number is fixed now, before other code stores or deletes rows. An error stays for
    /// the insert, where the pins have it (corpus:"Probe ASK More Shapes"/TestPage_New_BetweenAdjacentLines_ThrowsTheLineCannotBeSplit).
    pub(in crate::pages) fn fix_split_number(&mut self, st: &St) -> Result<(), Signal> {
        {
            let mut s = st.borrow_mut();
            if !(s.open && s.draft && s.dirty) || s.split.first_value || s.split.rows.is_empty() {
                return Ok(());
            }
            let split = &mut s.split;
            split.first_value = true;
            let above = split.neighbors().0;
            split.drop_deleted();
            // The pins start a line below a row that is still stored; only the assumption's probe deletes that row.
            split.pinned &= split.neighbors().0 == above;
        }
        let rec = self.page_rec(st);
        if !matches!(self.takes_split_number(&rec), Ok(true)) {
            return Ok(());
        }
        match self.listed_number(st, &rec) {
            Ok(number) => st.borrow_mut().split.number = Some(number),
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
            let number = match fixed {
                Some(number) => Ok(number),
                None => self.listed_number(st, &rec),
            };
            self.mark_listed_number(st, &rec, &number)?;
            let last = *self.table(&rec)?.keys[0].last().expect("a primary key");
            rec.borrow_mut().fields[last] = number?;
        }
        let key = self.row_key(&rec)?;
        let split = &mut st.borrow_mut().split;
        let cur = split.cur;
        if let Some(line) = split.rows.get_mut(cur) {
            *line = Some(key);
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

    /// The pins do not tell the listed rows from the rows stored at the insert: a line started the pinned way whose number
    /// (or error) both give is a clean pass, every other one runs under the assumption. In another order: the pinned scenario.
    fn mark_listed_number(&mut self, st: &St, rec: &Rec, number: &Result<Value, Signal>) -> Result<(), Signal> {
        let clean = if Self::reads_in_view_order(rec) {
            let Some(pinned) = self.split_order_known(st, rec)? else {
                return unsupported("AutoSplitKey on a part that is not read in primary key order");
            };
            pinned
        } else {
            let ty = self.split_key_type(rec)?;
            let (pinned, lower, place) = {
                let s = st.borrow();
                (s.split.pinned, s.split.neighbors().0, s.split.place())
            };
            let below = match lower {
                Some(l) => {
                    let after = FilterExpr::Gt(ops::convert(Value::Decimal(l), &ty)?);
                    self.split_stored(rec, false, RecordOp::FindFirst, after)?
                }
                None => None,
            };
            let stored = split_formula(lower, below, place, &ty).and_then(|n| ops::convert(Value::Decimal(n), &ty));
            match (number, &stored) {
                (Ok(a), Ok(b)) => pinned && key_number(a) == key_number(b),
                (Err(_), Err(_)) => pinned,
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

fn key_number(v: &Value) -> Option<D> {
    match v {
        Value::Integer(i) => Some(D::from(*i)),
        Value::BigInteger(i) => Some(D::from(*i)),
        Value::Decimal(d) => Some(*d),
        _ => None,
    }
}
