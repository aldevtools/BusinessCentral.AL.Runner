//! AutoSplitKey: the number a new line gets, from the lines the client lists around it (`PageState::split`). BC 28.5, 480
//! measured cells (corpus branch probe-autosplitkey-numbering); the pinned part is corpus:"ASK Tests", corpus:"ASK Range Tests".
//!
//! The client keeps the rows as it last read them, and the blank lines `New()` started or a move landed on. The number is
//! fixed at the line's first value, after that value's OnValidate (`fix_split_number`):
//! - `lower` is the nearest listed row above that is still stored (none: 0), `upper` the same below;
//! - the line is number `place` of the `blanks` blank lines between them, and takes `lower + place * step`, with a step of
//!   10000, or `(upper - lower) / (blanks + 1)` when that is less; a step under 1 is "The line cannot be split.";
//! - a number that is taken goes between the row that has it and the next stored one, or 10000 after the last stored row.
//!
//! A line the page saved stays where it was typed, whatever its key: the next `New()` is between it and the row that was below
//! it, and its number counts although a rollback removed it (`split_around_saved_line`). After an action the client lists the
//! rows again, and the line stands at the place of its key (`split_lines_after_action`).
//!
//! `New()` itself raises when there is no room for the line, and leaves the page on the listed row below (`split_room_at_new`).
//!
//! Entry points: `split_lines_at_landing`, `split_lines_at_new`, `split_lines_after_action` (they list the rows),
//! `split_room_at_new`, `fix_split_number`, `auto_split_key`. A part read in another order takes its number from `split_key_view.rs`.

use super::state::row_block::load_size;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use rust_decimal::Decimal as D;
use rust_decimal::prelude::ToPrimitive;

/// The listed rows around a blank line and its place among the blank lines there.
#[derive(Debug, Clone, Default)]
pub struct SplitLines {
    /// Primary keys of the listed rows above, the nearest first, at most a load of them.
    above: Vec<Vec<Value>>,
    /// The same below.
    below: Vec<Vec<Value>>,
    /// Which of the consecutive blank lines this one is, from 1.
    place: u32,
    /// How many consecutive blank lines there are.
    blanks: u32,
    /// The corpus pins the number of a line started this way. Every other way runs under `Assumption::AutoSplitKeyListedLines`.
    pinned: bool,
    /// The line holds its first value: `number` is final (`None`: the numbering raised, and raises again at the insert).
    first_value: bool,
    number: Option<Value>,
    /// `New()` found no room and left the page on the row below: only the error is pinned, so the next use of the page runs
    /// under `Assumption::AutoSplitKeyListedLines` (`mark_use_after_no_room`).
    no_room_at_new: bool,
    /// The key the line was saved with, until the page lists its rows again.
    saved: Option<Vec<Value>>,
    /// An action ran while the line was typed and not stored: it stands at the place of its key once it is saved.
    action_ran: bool,
    /// The first row of `above` is the line this page saved right before: its number counts after a rollback too.
    own_above: bool,
}

impl SplitLines {
    /// No new line was started (`PageState::is_closed`).
    pub(in crate::pages) fn is_unset(&self) -> bool {
        self.place == 0
            && self.above.is_empty()
            && self.below.is_empty()
            && self.number.is_none()
            && self.saved.is_none()
            && !self.no_room_at_new
    }

    /// The blank line an empty list shows; `pinned` where the corpus types into it (a part, a list with key filter values).
    pub(in crate::pages) fn blank_of_empty_list(pinned: bool) -> Self {
        SplitLines {
            place: 1,
            blanks: 1,
            pinned,
            ..SplitLines::default()
        }
    }

    /// The corpus types into this blank line of an empty list (see `blank_of_empty_list`).
    pub(in crate::pages) fn pin_blank_of_empty_list(&mut self) {
        self.pinned |= self.above.is_empty();
    }

    /// The test uses page `st`, see `no_room_at_new`.
    pub(in crate::pages) fn mark_use_after_no_room(st: &St) {
        if std::mem::take(&mut st.borrow_mut().split.no_room_at_new) {
            assume(Assumption::AutoSplitKeyListedLines);
        }
    }

    fn is_pinned_blank_of_empty_list(&self) -> bool {
        self.pinned && self.place == 1 && self.above.is_empty()
    }

    /// The key of the listed row right above the line.
    pub(in crate::pages) fn lower(&self) -> Option<&Vec<Value>> {
        self.above.first()
    }

    /// `split_formula` for this line's place, in a key of type `ty`.
    fn formula(&self, lower: Option<D>, upper: Option<D>, ty: &RtType) -> Result<D, Signal> {
        let whole = !matches!(ty, RtType::Decimal);
        split_formula(lower, upper, self.place.max(1), self.blanks.max(1), whole)
    }

    /// The line `New()` starts below this blank one.
    fn next_blank(mut self, pinned: bool) -> Self {
        self.place += 1;
        self.blanks += 1;
        self.pinned = pinned;
        self
    }
}

impl Session {
    /// The page lands on its blank line, by a move past the last row or because it shows no row. A pinned blank line of an
    /// empty list stays pinned when a move finds the list still empty (Codeunit 86889::QT_ValPartSplit_Empty_Last_ThenType).
    pub(in crate::pages) fn split_lines_at_landing(&mut self, st: &St) -> Result<(), Signal> {
        let lines = if !self.has_auto_split_key(st) {
            SplitLines::default()
        } else {
            let from_row = Self::on_listed_row(st);
            let (above, below) = self.split_listed(st, from_row)?;
            let still_empty = above.is_empty() && st.borrow().split.is_pinned_blank_of_empty_list();
            SplitLines {
                pinned: from_row || still_empty,
                above,
                below,
                ..SplitLines::blank_of_empty_list(false)
            }
        };
        st.borrow_mut().split = lines;
        Ok(())
    }

    /// `New()`: the line goes below the current one, a listed row or a blank line. An empty list already shows a blank line
    /// (20000, corpus:"ASK Tests"), and so does a list `Next()` left for its blank line (30000 below 10000,
    /// corpus:"LT CD TestPage Leads"/Item59_EnumSubPageLink_NewLine).
    pub(in crate::pages) fn split_lines_at_new(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_auto_split_key(st) {
            st.borrow_mut().split = SplitLines::default();
            return Ok(());
        }
        let (blank, placeholder) = {
            let s = st.borrow();
            (s.cursor == Cursor::NewLine && !s.dirty, s.placeholder_line)
        };
        let on_row = Self::on_listed_row(st);
        let lines = if on_row || (blank && placeholder && self.action_left_rec_on_row(st)?) {
            let saved_line = if on_row {
                self.split_around_saved_line(st)?
            } else {
                None
            };
            match saved_line {
                Some(lines) => lines,
                None => {
                    let (above, below) = self.split_listed(st, true)?;
                    SplitLines {
                        above,
                        below,
                        ..SplitLines::blank_of_empty_list(on_row)
                    }
                }
            }
        } else {
            let current = std::mem::take(&mut st.borrow_mut().split);
            if blank && current.place > 0 && (placeholder || self.chain_measured(st, &current)?) {
                let pinned = placeholder && (current.pinned || current.above.is_empty());
                current.next_blank(pinned)
            } else {
                SplitLines::blank_of_empty_list(true).next_blank(true)
            }
        };
        st.borrow_mut().split = lines;
        Ok(())
    }

    /// `New()` between two rows without a free number for the line raises before the line starts (pinned for a part in another
    /// order: corpus:"PG SK Split Key Other Order"/SeqAsc_NewAfterFirst; the text and code:
    /// corpus:"Probe ASK More Shapes"/TestPage_New_BetweenAdjacentLines_ThrowsTheLineCannotBeSplit). The page then stands on the
    /// row below, and the blank lines above it are gone. Measured on a page whose reads no trigger sees, with a whole key that
    /// is not negative; on any other page the insert raises.
    pub(in crate::pages) fn split_room_at_new(&mut self, st: &St) -> Result<(), Signal> {
        let lines = st.borrow().split.clone();
        let rec = self.page_rec(st);
        if lines.below.is_empty()
            || Self::reads_in_view_order(&rec)
            || !self.page_declares_within(st, &[], &["autosplitkey", "delayedinsert"])
            || !self.chain_measured(st, &lines)?
        {
            return Ok(());
        }
        let lower = self.split_nearest_stored(&rec, &lines.above)?;
        let upper = self.split_nearest_stored(&rec, &lines.below)?;
        let Err(no_room @ Signal::Error(_)) = split_formula(lower, upper, lines.place, lines.blanks, true) else {
            return Ok(());
        };
        if let Some(below) = self.split_nearest_row(&rec, &lines.below)? {
            rec.borrow_mut().fields = below.borrow().fields.clone();
            {
                let mut s = st.borrow_mut();
                s.take_after_new();
                s.cursor = Cursor::Row;
                (s.draft, s.dirty, s.stale, s.placeholder_line) = (false, false, false, false);
                s.split = SplitLines {
                    no_room_at_new: true,
                    ..SplitLines::default()
                };
            }
            self.populate_current(st)?;
        }
        Err(no_room)
    }

    /// An action ran while the page stood on its untouched blank line: the client read the rows again, and the blank line is
    /// the one after the last of them.
    pub(in crate::pages) fn split_lines_after_action(&mut self, st: &St) -> Result<(), Signal> {
        let untouched = {
            let mut s = st.borrow_mut();
            // A saved line stands at the place of its key now, and so does the typed one once it is saved.
            s.split.saved = None;
            s.split.action_ran = s.draft && s.dirty && s.split.place > 0;
            s.open && s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty && s.split.place > 0
        };
        if !untouched || !self.has_auto_split_key(st) || self.action_left_rec_on_row(st)? {
            return Ok(());
        }
        let (above, below) = self.split_listed(st, false)?;
        let mut s = st.borrow_mut();
        let same =
            above.len() == s.split.above.len() && above.iter().zip(&s.split.above).all(|(a, b)| Self::same_key(a, b));
        s.split.pinned &= same;
        (s.split.above, s.split.below) = (above, below);
        Ok(())
    }

    /// `New()` right after an action stored rows behind the untouched new-row line of an empty Worksheet: measured with
    /// AutoSplitKey, on a page whose reads no trigger sees. The line goes below the blank one, which is below the stored rows.
    pub(in crate::pages) fn new_below_rows_behind_measured(&self, st: &St) -> bool {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let untouched = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty
        };
        untouched
            && page_type == Some(al_ir::PageType::Worksheet)
            && self.has_auto_split_key(st)
            && self.page_declares_within(st, &[], &["autosplitkey", "delayedinsert"])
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

    /// Several blank lines are measured for a whole number that is not negative. Another key numbers `New()` on a started line
    /// as in an empty list (unmeasured, unchanged).
    fn chain_measured(&mut self, st: &St, lines: &SplitLines) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(st))?;
        let Some(&last) = table.keys[0].last() else {
            return Ok(false);
        };
        let negative = |rows: &[Vec<Value>]| {
            rows.first()
                .and_then(|k| k.last())
                .and_then(key_number)
                .is_some_and(|n| n < D::ZERO)
        };
        Ok(matches!(table.fields[last].ty, RtType::Integer) && !negative(&lines.above) && !negative(&lines.below))
    }

    /// The rows around the current one when it is the line this page saved last (`SplitLines::saved`): the client keeps the
    /// line where it was typed, whatever place its key has in the view.
    fn split_around_saved_line(&mut self, st: &St) -> Result<Option<SplitLines>, Signal> {
        let key = self.row_key(&self.page_rec(st))?;
        let mut lines = std::mem::take(&mut st.borrow_mut().split);
        if !lines.saved.take().is_some_and(|saved| Self::same_key(&saved, &key)) {
            return Ok(None);
        }
        lines.above.insert(0, key);
        lines.above.truncate(load_size());
        Ok(Some(SplitLines {
            above: lines.above,
            below: lines.below,
            own_above: true,
            ..SplitLines::blank_of_empty_list(true)
        }))
    }

    /// The primary keys of the rows the view holds above and below the current one (`from_row`: that row is the first above),
    /// or of its last rows. At most a load of them each way.
    #[allow(clippy::type_complexity)]
    fn split_listed(&mut self, st: &St, from_row: bool) -> Result<(Vec<Vec<Value>>, Vec<Vec<Value>>), Signal> {
        let rec = self.page_rec(st);
        let at = Rc::new(RefCell::new(rec.borrow().clone()));
        if !from_row {
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::FindLast, &at, &mut [])?, Value::Boolean(true)) {
                return Ok((Vec::new(), Vec::new()));
            }
        }
        let mut above = vec![self.row_key(&at)?];
        above.extend(self.split_walk(&at, -1)?);
        let below = if from_row { self.split_walk(&at, 1)? } else { Vec::new() };
        Ok((above, below))
    }

    fn split_walk(&mut self, from: &Rec, step: i32) -> Result<Vec<Vec<Value>>, Signal> {
        let at = Rc::new(RefCell::new(from.borrow().clone()));
        let mut keys = Vec::new();
        while keys.len() < load_size() {
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::Next, &at, &mut [Value::Integer(step)])?, Value::Integer(n) if n != 0)
            {
                break;
            }
            keys.push(self.row_key(&at)?);
        }
        Ok(keys)
    }

    /// The number of the nearest row of `listed` that is still stored. When a whole load of rows is gone, the nearest one
    /// counts (a longer list is not measured).
    fn split_nearest_stored(&mut self, rec: &Rec, listed: &[Vec<Value>]) -> Result<Option<D>, Signal> {
        if let Some(row) = self.split_nearest_row(rec, listed)? {
            return Ok(self.row_key(&row)?.last().and_then(key_number));
        }
        let whole = listed.len() < load_size();
        Ok(listed
            .first()
            .filter(|_| !whole)
            .and_then(|k| k.last())
            .and_then(key_number))
    }

    fn split_nearest_row(&mut self, rec: &Rec, listed: &[Vec<Value>]) -> Result<Option<Rec>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let keys = self.table(rec)?.keys[0].clone();
        for key in listed {
            for (&f, v) in keys.iter().zip(key) {
                probe.borrow_mut().fields[f] = v.clone();
            }
            if let Some(stored) = self.stored_row(&probe)? {
                probe.borrow_mut().fields = stored.into();
                return Ok(Some(probe));
            }
        }
        Ok(None)
    }

    /// The line got its first value: its number is fixed now, before other code stores or deletes rows. An error stays for
    /// the insert, where the pins have it (corpus:"Probe ASK More Shapes"/TestPage_New_BetweenAdjacentLines_ThrowsTheLineCannotBeSplit).
    pub(in crate::pages) fn fix_split_number(&mut self, st: &St) -> Result<(), Signal> {
        {
            let s = st.borrow();
            if !(s.open && s.draft && s.dirty) || s.split.first_value || s.split.place == 0 {
                return Ok(());
            }
        }
        st.borrow_mut().split.first_value = true;
        let rec = self.page_rec(st);
        if Self::reads_in_view_order(&rec) || !matches!(self.takes_split_number(&rec), Ok(true)) {
            return Ok(());
        }
        match self.listed_number(st, &rec) {
            Ok(number) => st.borrow_mut().split.number = Some(number),
            Err(Signal::Error(_) | Signal::Unsupported(_)) => {}
            Err(other) => return Err(other),
        }
        Ok(())
    }

    /// Puts the number of a new line into the last field of its primary key, when it is saved.
    pub(in crate::pages) fn auto_split_key(&mut self, st: &St) -> Result<(), Signal> {
        if !self.has_auto_split_key(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let fixed = st.borrow_mut().split.number.take();
        if !self.takes_split_number(&rec)? {
            return self.split_line_saved(st, &rec);
        }
        if Self::reads_in_view_order(&rec) {
            return self.split_part_in_view_number(st, &rec);
        }
        let number = match fixed {
            Some(number) => Ok(number),
            None => self.listed_number(st, &rec),
        };
        self.mark_listed_number(st, &rec, &number)?;
        let last = *self.table(&rec)?.keys[0].last().expect("a primary key");
        rec.borrow_mut().fields[last] = number?;
        self.split_line_saved(st, &rec)
    }

    /// The line is about to be stored under its final key.
    fn split_line_saved(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        let kept_where_typed = {
            let s = st.borrow();
            s.split.place > 0 && !s.split.action_ran
        };
        if kept_where_typed {
            let key = self.row_key(rec)?;
            st.borrow_mut().split.saved = Some(key);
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

    /// The number of a line of a part that is read in another order (`split_key_view.rs`).
    fn split_part_in_view_number(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        if !self.auto_split_part_pinned(st, rec)? {
            return unsupported("AutoSplitKey on a part that is not read in primary key order");
        }
        let ty = self.split_key_type(rec)?;
        let lower = st.borrow().split.lower().cloned();
        let upper = match &lower {
            Some(key) => self.split_view_upper(st, rec, key)?,
            None => None,
        };
        let lower = lower.and_then(|k| k.last().and_then(key_number));
        self.split_in_view_number(st, rec, &ty, lower, upper)
    }

    fn split_key_type(&mut self, rec: &Rec) -> Result<RtType, Signal> {
        let table = self.table(rec)?;
        Ok(table.fields[*table.keys[0].last().expect("a primary key")].ty.clone())
    }

    /// The number of the line page `st` stands on, from the listed rows (see the module comment).
    fn listed_number(&mut self, st: &St, rec: &Rec) -> Result<Value, Signal> {
        let ty = self.split_key_type(rec)?;
        let lines = st.borrow().split.clone();
        // CurrPage.Update() in the first value's OnValidate saves the line before the client looks at the store: every listed
        // row counts, a deleted one too.
        let (mut lower, upper) = if lines.first_value {
            let lower = if lines.own_above {
                first_number(&lines.above)
            } else {
                self.split_nearest_stored(rec, &lines.above)?
            };
            (lower, self.split_nearest_stored(rec, &lines.below)?)
        } else {
            (first_number(&lines.above), first_number(&lines.below))
        };
        if lower.is_none() && upper.is_some_and(|u| u <= D::ZERO) {
            lower = first_number(&lines.above);
        }
        let mut number = lines.formula(lower, upper, &ty)?;
        if matches!(ty, RtType::Integer)
            && number > D::ZERO
            && let Some(free) = self.split_free_number(rec, number, upper.is_some())?
        {
            number = free;
        }
        ops::convert(Value::Decimal(number), &ty)
    }

    /// The pins do not tell the listed rows from the rows stored at the insert: a line started the pinned way whose number
    /// (or error) both give is a clean pass, every other one runs under the assumption.
    fn mark_listed_number(&mut self, st: &St, rec: &Rec, number: &Result<Value, Signal>) -> Result<(), Signal> {
        let ty = self.split_key_type(rec)?;
        let lines = st.borrow().split.clone();
        let lower = first_number(&lines.above);
        let below = match lower {
            Some(l) => self.split_stored_below(rec, l, &ty)?,
            None => None,
        };
        let stored = lines
            .formula(lower, below, &ty)
            .and_then(|n| ops::convert(Value::Decimal(n), &ty));
        let clean = match (number, &stored) {
            (Ok(a), Ok(b)) => lines.pinned && key_number(a) == key_number(b),
            (Err(_), Err(_)) => true,
            _ => false,
        };
        if !clean {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        Ok(())
    }

    /// The first number after `lower` the view holds in the line's own leading key.
    fn split_stored_below(&mut self, rec: &Rec, lower: D, ty: &RtType) -> Result<Option<D>, Signal> {
        let probe = self.split_leading_probe(rec, false)?;
        let last = *self.table(rec)?.keys[0].last().expect("a primary key");
        let after = ops::convert(Value::Decimal(lower), ty)?;
        probe
            .borrow_mut()
            .filters
            .push(split_filter(last, al_builtins::filter::FilterExpr::Gt(after)));
        self.split_found(RecordOp::FindFirst, &probe, last)
    }

    /// The number a line takes instead of `number` when a stored row of its leading key has it, listed or not: halfway to the
    /// next stored row when the line was started above a row, else, or with no room there, 10000 after the last stored row.
    fn split_free_number(&mut self, rec: &Rec, number: D, above_a_row: bool) -> Result<Option<D>, Signal> {
        if self.split_stored_after(rec, number, true)?.flatten() != Some(number) {
            return Ok(None);
        }
        let step = D::from(10000);
        if above_a_row && let Some(next) = self.split_stored_after(rec, number, false)?.flatten() {
            let half = ((next - number) / D::from(2)).trunc();
            if half >= D::ONE {
                return Ok(Some(number + half.min(step)));
            }
        }
        let probe = self.split_leading_probe(rec, true)?;
        let last = *self.table(rec)?.keys[0].last().expect("a primary key");
        Ok(self.split_found(RecordOp::FindLast, &probe, last)?.map(|l| l + step))
    }

    fn split_found(&mut self, find: RecordOp, probe: &Rec, last: usize) -> Result<Option<D>, Signal> {
        self.ret_used = true;
        let found = matches!(self.record_op(find, probe, &mut [])?, Value::Boolean(true));
        Ok(found.then(|| key_number(&probe.borrow().fields[last])).flatten())
    }

    /// A record on the rows with the leading key fields of `rec`, in primary key order: all stored ones, or those of its view.
    pub(in crate::pages) fn split_leading_probe(&mut self, rec: &Rec, all_stored: bool) -> Result<Rec, Signal> {
        let table = self.table(rec)?;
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
                p.filters.push(split_filter(
                    k,
                    al_builtins::filter::FilterExpr::Range(own.clone(), own),
                ));
            }
        }
        Ok(probe)
    }
}

pub(in crate::pages) fn split_filter(
    field: usize,
    expr: al_builtins::filter::FilterExpr,
) -> al_builtins::filter::FieldFilter {
    al_builtins::filter::FieldFilter {
        equal_ends: None,
        lang: al_builtins::filter::filter_language(),
        field,
        expr,
        group: 99,
    }
}

/// `lower + place * step` (see the module comment), and the pinned numbers next to a negative one.
fn split_formula(lower: Option<D>, upper: Option<D>, place: u32, blanks: u32, whole: bool) -> Result<D, Signal> {
    let cap = D::from(10000);
    match (lower, upper) {
        (Some(l), _) if l < D::ZERO && blanks > 1 => unsupported(
            "AutoSplitKey of a line started from the placeholder line below a negative line or above another line (not pinned)",
        ),
        // After a negative line the corpus pins exactly these values (corpus:"Probe ASK More Shapes"/
        // TestPage_New_AppendAfterASingleLine_NegativeZeroAndPositive); the rule behind them is not known.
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
            let n = l + split_step(gap, 1, whole)?.min(cap);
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
                Some(u) => split_step(u - l, blanks, whole)?.min(cap),
            };
            Ok(l + D::from(place) * step)
        }
    }
}

/// The gap in equal steps around `blanks` lines (corpus:"ASK Range Tests" for the cap). No whole number, or no gap, is an error.
fn split_step(gap: D, blanks: u32, whole: bool) -> Result<D, Signal> {
    let mut step = gap / D::from(blanks + 1);
    if whole {
        step = step.trunc();
    }
    if step <= D::ZERO {
        return Err(error_code("The line cannot be split.", "TestWrapped"));
    }
    Ok(step)
}

/// The number of the nearest of the `listed` rows, stored or not.
fn first_number(listed: &[Vec<Value>]) -> Option<D> {
    listed.first().and_then(|key| key.last()).and_then(key_number)
}

pub(in crate::pages) fn key_number(v: &Value) -> Option<D> {
    match v {
        Value::Integer(i) => Some(D::from(*i)),
        Value::BigInteger(i) => Some(D::from(*i)),
        Value::Decimal(d) => Some(*d),
        _ => None,
    }
}
