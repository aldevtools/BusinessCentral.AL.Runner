//! The rows code stores, deletes or renames while an AutoSplitKey page lists them (`SplitLines::waiting`).
//!
//! The client learns of them only at its next call to the server (`arrive`), and until then its moves walk the old rows. One
//! `Delete` takes its row out of the list, a `Rename` puts the new key in the old one's place, an `Insert` goes to the END of
//! the list, and any `DeleteAll`, also one that deletes nothing, makes the client read its rows again in the order of the page.
//! Several changes of one row arrive as their net effect (`Net`).
//!
//! | call to the server | what else it does |
//! |---|---|
//! | save of a line, then `First`, `Previous`, `GoToKey`, `GoToRecord`, a search; a host field's OnValidate | - |
//! | a value on a stored row, from a field with code or a relation | an inserted row is never listed |
//! | the first value of a blank line, from a field with code or a relation | the same, and a `DeleteAll` goes on waiting |
//! | `New()` (`new_line`) | the page goes to the first inserted row; after a `DeleteAll` the line is the last one |
//! | `Last()`, and `Next()` after a save (`go`) | the row to go to is fixed before the changes arrive |
//! | `Next()` past the last row (`past_the_end`) or on an untouched blank line (`next_on_blank`) | an inserted row is the next one |
//!
//! A page with OnAfterGetCurrRecord reads the row a move lands on: only a save brings its changes, and a row that is gone leaves
//! the list when a move lands on it (`walk_reading_rows`).
//!
//! This file knows the list only. `../split_lines.rs` and `moves.rs` read the store, show the rows and raise.

use super::*;

/// A change code made to the stored rows.
#[derive(Debug, Clone)]
pub(crate) enum RowChange {
    Inserted(RowKey),
    Removed(RowKey),
    /// The old key and the new one.
    Renamed(RowKey, RowKey),
    /// A `DeleteAll`, whatever it deleted.
    Many,
}

/// What the waiting changes come to, row by row.
#[derive(Debug, Default)]
struct Net {
    again: bool,
    removed: Vec<RowKey>,
    renamed: Vec<(RowKey, RowKey)>,
    inserted: Vec<RowKey>,
}

impl Net {
    fn of(waiting: &[RowChange]) -> Net {
        let mut net = Net::default();
        for change in waiting {
            match change {
                RowChange::Many => net.again = true,
                RowChange::Inserted(key) => net.inserted.push(key.clone()),
                RowChange::Removed(key) => match net.inserted_at(key) {
                    Some(i) => drop(net.inserted.remove(i)),
                    None => {
                        let listed = net.listed_as(key);
                        net.removed.push(listed);
                    }
                },
                RowChange::Renamed(old, new) => match net.inserted_at(old) {
                    Some(i) => net.inserted[i] = new.clone(),
                    None => {
                        let listed = net.listed_as(old);
                        net.renamed.push((listed, new.clone()));
                    }
                },
            }
        }
        net
    }

    fn inserted_at(&self, key: &[Value]) -> Option<usize> {
        self.inserted.iter().position(|k| Session::same_key(k, key))
    }

    /// The key the client lists the row under that is stored as `key` now; an earlier `Rename` of it no longer counts.
    fn listed_as(&mut self, key: &[Value]) -> RowKey {
        match self.renamed.iter().position(|(_, new)| Session::same_key(new, key)) {
            Some(i) => self.renamed.remove(i).0,
            None => key.to_vec(),
        }
    }

    fn removes(&self, key: &[Value]) -> bool {
        self.removed.iter().any(|k| Session::same_key(k, key))
    }
}

/// The call to the server that brings the waiting changes.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Call {
    /// The first value of a blank line.
    FirstValue,
    /// A value on a stored row.
    RowValue,
    /// Every other one.
    Page,
}

/// What an arrival did.
#[derive(Debug, Default)]
pub(super) struct Arrived {
    /// The client read its rows again.
    again: bool,
    /// The rows that went to the end of the list.
    inserted: Vec<RowKey>,
}

/// Where `New()` left the page.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum NewLine {
    /// On the new line, between the rows around it.
    Between,
    /// On the new line, below the last row: the rows were read again.
    Last,
    /// On a row code inserted.
    Inserted,
}

impl SplitLines {
    /// The next call to the server reads the rows again, so it needs the stored ones.
    pub(super) fn waits_for_all_rows(&self) -> bool {
        self.waiting.iter().any(|c| matches!(c, RowChange::Many))
    }

    fn goes_to(&mut self, key: &[Value]) {
        self.cur = self.position(key).unwrap_or(self.cur);
    }

    /// The waiting changes reach the client. `stored`: the rows of the view, read only when `waits_for_all_rows`.
    pub(super) fn arrive(&mut self, at: Call, stored: &[RowKey]) -> Arrived {
        let mut net = Net::of(&self.waiting);
        if net.again && at == Call::FirstValue {
            return Arrived::default();
        }
        self.waiting.clear();
        if net.again {
            self.read_stored(stored);
            return Arrived {
                again: true,
                inserted: Vec::new(),
            };
        }
        if at != Call::Page {
            net.inserted.clear();
        }
        let line = self.cur;
        let mut rows = Vec::with_capacity(self.rows.len() + net.inserted.len());
        for (i, row) in std::mem::take(&mut self.rows).into_iter().enumerate() {
            if i == line {
                self.cur = rows.len();
            }
            match row {
                Some(key) if net.removes(&key) => {}
                Some(key) => {
                    let new = net.renamed.iter().find(|(old, _)| Session::same_key(old, &key));
                    self.out_of_order |= new.is_some();
                    rows.push(Some(new.map_or(key, |(_, new)| new.clone())));
                }
                None => rows.push(None),
            }
        }
        self.out_of_order |= !net.inserted.is_empty();
        rows.extend(net.inserted.iter().cloned().map(Some));
        self.cur = self.cur.min(rows.len().saturating_sub(1));
        self.rows = rows;
        Arrived {
            again: false,
            inserted: net.inserted,
        }
    }

    /// The client reads its rows again and stays on its row; without it, it goes to the first one.
    fn read_stored(&mut self, stored: &[RowKey]) {
        let here = self.rows.get(self.cur).cloned().flatten();
        self.rows = stored.iter().cloned().map(Some).collect();
        self.out_of_order = false;
        self.cur = match here {
            Some(key) => self.position(&key).unwrap_or(0),
            None => self.cur.min(self.rows.len()),
        };
    }

    /// The move `how` after the page saved the line it leaves (`saved`) or had nothing to save. `false`: it stays.
    pub(super) fn walk(&mut self, how: PageMethod, saved: bool, stored: &[RowKey]) -> bool {
        let from = self.cur;
        match how {
            PageMethod::First | PageMethod::Previous => {
                if saved {
                    self.arrive(Call::Page, stored);
                }
                match how {
                    // To the blank line, and the answer is No.
                    PageMethod::First if self.blank_first => {
                        self.cur = 0;
                        return false;
                    }
                    PageMethod::First => self.cur = self.rows.iter().position(Option::is_some).unwrap_or(0),
                    _ if self.cur == 0 => return false,
                    _ => self.cur -= 1,
                }
            }
            PageMethod::Last => {
                let last = self.rows.iter().rposition(Option::is_some).unwrap_or(from);
                self.go(last, true, stored);
            }
            _ if self.rows.get(from).is_none_or(Option::is_none) => return self.next_on_blank(stored),
            _ if from + 1 < self.rows.len() && saved => self.go(from + 1, false, stored),
            _ if from + 1 < self.rows.len() => self.cur += 1,
            _ => self.past_the_end(stored),
        }
        true
    }

    /// The page goes to line `to`, and the changes arrive on the way. A row that is gone by then: `Last()` goes to the first row
    /// after a `DeleteAll` and to the last line otherwise, `Next()` stays.
    fn go(&mut self, to: usize, last: bool, stored: &[RowKey]) {
        let here = self.cur;
        let (from, target) = (self.rows[here].clone(), self.rows[to].clone());
        let removed = target.as_ref().is_some_and(|key| Net::of(&self.waiting).removes(key));
        // The line the page goes to is the current one while the changes arrive, so it keeps its place.
        self.cur = if removed && !last { here } else { to };
        if self.arrive(Call::Page, stored).again {
            let found = target.and_then(|key| self.position(&key));
            let stays = || from.and_then(|key| self.position(&key));
            self.cur = found.or_else(|| if last { None } else { stays() }).unwrap_or(0);
        } else if removed && last {
            self.cur = self.rows.len().saturating_sub(1);
        }
    }

    /// `Next()` from the last row: a row that code inserted is the next one, else the blank line below the last row.
    fn past_the_end(&mut self, stored: &[RowKey]) {
        let here = self.rows[self.cur].clone();
        let removed = here.as_ref().is_some_and(|key| Net::of(&self.waiting).removes(key));
        let again = self.arrive(Call::Page, stored).again;
        let gone = removed || (again && here.is_some_and(|key| self.position(&key).is_none()));
        let next = if gone { self.rows.len() } else { self.cur + 1 };
        if next >= self.rows.len() {
            self.rows.push(None);
        }
        self.cur = next;
    }

    /// `Next()` on an untouched blank line stays there, unless code inserted a row or the rows are read again.
    fn next_on_blank(&mut self, stored: &[RowKey]) -> bool {
        let arrived = self.arrive(Call::Page, stored);
        if arrived.again {
            self.cur = self.rows.len();
            self.rows.push(None);
        } else if let Some(first) = arrived.inserted.first() {
            self.goes_to(first);
        }
        arrived.again || !arrived.inserted.is_empty()
    }

    /// `New()`: the changes arrive and the line starts below the current one, or in the place of the row that is gone.
    pub(super) fn new_line(&mut self, stored: &[RowKey]) -> NewLine {
        let net = Net::of(&self.waiting);
        let removed = |row: &Option<RowKey>| row.as_ref().is_some_and(|key| net.removes(key));
        let line_gone = self.rows.get(self.cur).is_some_and(&removed);
        let place = self.cur - self.rows[..self.cur].iter().filter(|r| removed(r)).count();
        let arrived = self.arrive(Call::Page, stored);
        if arrived.again {
            self.cur = self.rows.len();
            self.rows.push(None);
            return NewLine::Last;
        }
        self.cur = if line_gone { place } else { self.cur + 1 };
        self.rows.insert(self.cur, None);
        match arrived.inserted.first() {
            Some(first) => {
                self.goes_to(first);
                NewLine::Inserted
            }
            None => NewLine::Between,
        }
    }

    /// The move `how` of a page with OnAfterGetCurrRecord. `stored`: whether a row is still stored. `false`: it stays.
    pub(super) fn walk_reading_rows(&mut self, how: PageMethod, mut stored: impl FnMut(&[Value]) -> bool) -> bool {
        let from = self.cur;
        let to = match how {
            PageMethod::First => 0,
            PageMethod::Last => self.rows.iter().rposition(Option::is_some).unwrap_or(from),
            PageMethod::Previous => from.saturating_sub(1),
            _ => from + 1,
        };
        match self.rows.get(to) {
            None if self.rows[from].is_none() => return false,
            None => self.rows.push(None),
            Some(Some(key)) if to != from && !stored(key) => {
                self.rows.remove(to);
                self.cur = to.saturating_sub(1);
                return self.cur != from;
            }
            Some(_) => {}
        }
        self.cur = to;
        to != from
    }
}

#[cfg(test)]
mod tests;
