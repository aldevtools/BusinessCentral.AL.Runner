//! What the server's data cache can answer of one table: the record of the earlier reads ([`Cached`]) and the one rule that says
//! whether it answers a later read ([`Cached::answers`]). A read it cannot answer goes to the database and starts the transaction
//! of an OnCompanyOpen subscriber (corpus PR 2939, assumption `company-open-pending-transaction`). It answers a query that was read
//! before: the same method with the same filters, and for a Get the same key. It holds no rows and knows no record variable: the
//! caller (al-vm `server_reads.rs`) says which read it was.

use Kind::*;
use std::collections::BTreeMap;

/// A read method, as the cells tell them apart, the first seven in the order of [`cells`]. The others are what a `Set` or a `Get` came
/// to be.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Kind {
    Count,
    IsEmpty,
    Get,
    FindFirst,
    FindLast,
    /// `Find('-')`.
    Find,
    /// A `FindSet` without a `Next`.
    Set,
    /// A `FindSet` that `Next` read to its end, of at most [`CACHED_ROWS`] rows.
    WholeSet,
    /// The same of more rows.
    LargeSet,
    /// A `FindSet` with a `Next`, not at its end.
    HalfSet,
    /// A `Get` of a key no row has.
    Missing,
}

/// The most rows of a FindSet read to its end that the cache answers again: 1024 rows are, 1025 are not, whatever their size (a
/// standalone probe for corpus PR 2939, BC 28.5 and 29.0).
const CACHED_ROWS: u32 = 1024;

/// How the read looked at the table.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum View {
    /// No filter, no mark, the primary key, at UpdateNoLocks. SetLoadFields, a RecordRef, ChangeCompany to the own company, a
    /// Record.LockTable before it and, for a Count, another key change nothing.
    Plain,
    Browse,
    Snapshot,
    /// Filtered.
    Filter,
    /// Marked, or under ReadIsolation ReadUncommitted: the same cells.
    Mark,
    /// In another key. A Count in another key is [`View::Plain`].
    Key,
    /// Under ReadIsolation UpdLock or RepeatableRead.
    Locking,
    /// An IsEmpty or a FindSet through a RecordRef. A Count, FindFirst, FindLast or Get through one is [`View::Plain`].
    RecordRef,
}

/// One read. `filters`: those of a [`View::Filter`], in any text that tells two of them apart, else `""`. `key`: what a Get asked for, or
/// the row a filter of a FindFirst or FindLast keeps by its primary key. `found`: it returned a row, or a Count above 0, or an IsEmpty
/// false.
#[derive(Debug, Clone)]
pub struct Read<K> {
    pub kind: Kind,
    pub view: View,
    pub filters: String,
    pub key: Option<K>,
    pub found: bool,
}

impl<K> Read<K> {
    pub(super) fn with_key<L>(self, key: impl Fn(K) -> L) -> Read<L> {
        Read {
            kind: self.kind,
            view: self.view,
            filters: self.filters,
            key: self.key.map(key),
            found: self.found,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Answer {
    /// Whether the cache answers the read.
    Known(bool),
    /// No cell covers it.
    NotMeasured,
}

/// The reads of one table since its last write.
#[derive(Debug, Clone)]
pub struct Cached<K> {
    /// Nothing but what is noted here can be in the cache.
    complete: bool,
    /// The same for the Gets alone, from before the first row too.
    gets_complete: bool,
    /// The reads by their filters, `""`: without one, in [`View::Plain`], [`View::Browse`] or [`View::Snapshot`].
    queries: BTreeMap<String, Query>,
    /// The reads with [`View::Mark`] or [`View::Key`], and whether one was [`View::Locking`].
    other: Kinds,
    locking: bool,
    /// A read was one at Browse or Snapshot.
    at_other_type: bool,
    /// The keys a Get asked for, whatever its filters: a Get does not use them (the GT_FILT cells of Table_* and Kind_*). `false`: a write
    /// since then that no cell has.
    gets: BTreeMap<K, bool>,
}

/// The reads with the same filters.
#[derive(Debug, Clone, Default)]
struct Query {
    /// Those that returned a row, and those that did not.
    found: Kinds,
    empty: Kinds,
    /// The Find and FindSet of rows the subscriber that runs now made ([`Cached::subscriber_starts`]): the same again is
    /// answered, once a Commit ended the transaction the first one started (E_SAME_FD, E_SAME_FS, E_SAME_FS2).
    own: Kinds,
    /// The rows the FindSet read so far. 0: none, or it came to its end, or another FindSet took its place.
    set_rows: u32,
}

impl Query {
    /// The reads that returned a row, with what the FindSet is by now when it did not come to its end.
    fn found(&self) -> Kinds {
        let mut found = self.found;
        match self.set_rows {
            0 => (),
            1 => found.add(Set),
            _ => found.add(HalfSet),
        }
        found
    }

    /// The same read of a table without a row again; after a FindSet also IsEmpty and Count.
    fn answered_empty(&self, kind: Kind) -> bool {
        let kind = if kind == WholeSet { Set } else { kind };
        self.empty.has(kind) || (self.empty.has(Set) && matches!(kind, IsEmpty | Count))
    }
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
struct Kinds(u16);

impl Kinds {
    fn add(&mut self, kind: Kind) {
        self.0 |= 1 << kind as u8;
    }
    fn has(self, kind: Kind) -> bool {
        self.0 & (1 << kind as u8) != 0
    }
    fn iter(self) -> impl Iterator<Item = Kind> {
        let first = [Count, IsEmpty, Get, FindFirst, FindLast, Find, Set];
        let all = first.into_iter().chain([WholeSet, LargeSet, HalfSet, Missing]);
        all.filter(move |k| self.has(*k))
    }
    fn none_but(self, kind: Kind) -> bool {
        self.0 & !(1 << kind as u8) == 0
    }
    fn and(self, more: Kinds) -> Kinds {
        Kinds(self.0 | more.0)
    }
}

/// Whether an earlier read of a table with rows answers a later one, for `later` [`View::Plain`] two reads with the same filters or two
/// without any, else a plain one and then one in the view `later`: a Count, IsEmpty, Get, FindFirst, FindLast,
/// Find('-') and FindSet, in this order (corpus PR 2939: the pair table, FindSetToEnd_*, FindSetHalf_1000Rows, FindLastAndGet_*, RowLimit_*, Mixed_After*, and the FILT
/// cells of Table_* and Kind_*). `+` answered, `-` not, `?` no cell, `~` answered when it is a read of the row the Get asked for, else no
/// cell. A Get is answered by one of its own key, whatever the table says.
fn cells(later: View, earlier: Kind) -> &'static [u8; 7] {
    match (later, earlier) {
        (View::Plain, Count) => b"++-----",
        (View::Plain, IsEmpty | Find | Set) => b"-+-----",
        (View::Plain, Get | Missing) => b"-------",
        (View::Plain, FindFirst) => b"-+-+---",
        (View::Plain, FindLast) => b"-+--+--",
        (View::Plain, WholeSet) => b"++-+-++",
        (View::Plain, LargeSet) => b"++-----",
        (View::Plain, HalfSet) => b"-+-----",
        (View::Filter | View::Mark, Count | FindFirst | FindLast | WholeSet) => b"-----??",
        (View::Filter, IsEmpty) => b"?-?????",
        (View::Filter, Get) => b"--?~~??",
        (View::Mark, Get) => b"--?--??",
        (View::Key, Count | FindFirst | FindLast | WholeSet) => b"?+---??",
        (View::Key, Get) => b"?-?--??",
        _ => b"???????",
    }
}

/// The write between two reads.
#[derive(Debug, Clone)]
pub enum Write<K> {
    Insert(K),
    Modify(K),
    Delete(K),
    /// A DeleteAll without a filter.
    DeleteAll,
}

impl<K> Write<K> {
    pub(super) fn with_key<L>(self, key: impl Fn(K) -> L) -> Write<L> {
        match self {
            Write::Insert(k) => Write::Insert(key(k)),
            Write::Modify(k) => Write::Modify(key(k)),
            Write::Delete(k) => Write::Delete(key(k)),
            Write::DeleteAll => Write::DeleteAll,
        }
    }
}

impl<K: Ord> Cached<K> {
    /// `complete`: the table took its first row now, so nobody read a row of it before.
    pub fn new(complete: bool) -> Self {
        Cached {
            complete,
            gets_complete: true,
            queries: BTreeMap::new(),
            other: Kinds::default(),
            locking: false,
            at_other_type: false,
            gets: BTreeMap::new(),
        }
    }

    /// The table took its first row, `key`: every answer from before it was made of no row, whoever asked. Only a Get of another
    /// key is answered as before.
    pub fn first_row(&mut self, key: K) {
        let (gets, gets_complete) = (std::mem::take(&mut self.gets), self.gets_complete);
        *self = Cached {
            gets,
            gets_complete,
            ..Self::new(true)
        };
        self.written(&Write::Insert(key));
    }

    /// Something no cell covers reached the table.
    pub fn unexplained(&mut self) {
        *self = Self::new(false);
        self.gets_complete = false;
    }

    /// A read no cell covers: what the cache holds stays in it.
    pub fn other_read(&mut self) {
        (self.complete, self.gets_complete) = (false, false);
    }

    /// The next row of the last FindSet, with `filters`, was read, or its end.
    pub fn next(&mut self, filters: &str, end: bool) {
        let query = self.queries.get_mut(filters).filter(|q| q.set_rows > 0);
        let Some(q) = query else {
            // The table was written on its way.
            return self.other_read();
        };
        match q.set_rows {
            _ if !end => return q.set_rows += 1,
            1..=CACHED_ROWS => q.found.add(WholeSet),
            _ => q.found.add(LargeSet),
        }
        q.set_rows = 0;
    }

    /// Another subscriber starts: its own Find and FindSet begin.
    pub fn subscriber_starts(&mut self) {
        self.queries.values_mut().for_each(|q| q.own = Kinds::default());
    }

    /// A committed write answers nothing any more, but a Get of a key it did not change, or of the row it deleted.
    pub fn written(&mut self, write: &Write<K>) {
        self.queries.clear();
        (self.other, self.locking, self.at_other_type) = Default::default();
        match write {
            Write::Modify(k) => _ = self.gets.remove(k),
            Write::Insert(k) => _ = self.gets.get_mut(k).map(|sure| *sure = false),
            Write::Delete(_) => (),
            Write::DeleteAll => {
                self.complete = false;
                self.gets.values_mut().for_each(|sure| *sure = false);
            }
        }
    }

    pub fn answers(&self, read: &Read<K>) -> Answer {
        let three = matches!(read.kind, Count | FindFirst | FindLast);
        let plain = self.queries.get("");
        let same = plain.is_some_and(|q| q.found.has(read.kind));
        let set_of_none = plain.is_some_and(|q| q.empty.has(Set));
        match read.view {
            View::Plain | View::Filter | View::Mark | View::Key => self.answers_by_cells(read),
            View::Browse if three && same => Answer::Known(true),
            View::RecordRef if read.kind == IsEmpty && same => Answer::Known(true),
            // A FindSet of no row after a plain one of no row (corpus-pr2655:"LT COS Tests"/CompanyOpen_AfterRecordRefRead_TransactionTypes,
            // after the FINDSET cells of the same codeunit).
            View::RecordRef if read.kind == Set && !read.found && set_of_none => Answer::Known(true),
            View::Snapshot if (self.complete && three && same) || (read.kind == Count && self.is_untouched()) => {
                Answer::Known(false)
            }
            _ => Answer::NotMeasured,
        }
    }

    /// The same for a table every session of the server reads: it may hold any read without a filter and any row by its key, so only a
    /// filtered Count, FindFirst or IsEmpty that keeps a row and a Get of a key no row has are answered (the OWN cells of Table_COMPANY,
    /// Table_USER and Table_MEDIA). `alone`: the run has one test codeunit. A read an earlier codeunit made is not held here and no cell
    /// has two codeunits, so only then is a read known to go to the database.
    pub fn answers_shared(&self, read: &Read<K>, alone: bool) -> Answer {
        let own = match read.kind {
            Get => !read.found && matches!(read.view, View::Plain | View::Filter),
            Count | FindFirst | IsEmpty => read.found && read.view == View::Filter,
            _ => false,
        };
        let answer = match self.answers(read) {
            _ if !own => Answer::NotMeasured,
            Answer::NotMeasured if self.gets_complete => Answer::Known(false),
            answer => answer,
        };
        match answer {
            Answer::Known(false) if !alone => Answer::NotMeasured,
            answer => answer,
        }
    }

    fn is_untouched(&self) -> bool {
        let nothing = self.queries.is_empty() && self.other == Kinds::default();
        self.complete && nothing && !self.locking && self.gets.is_empty()
    }

    fn answers_by_cells(&self, read: &Read<K>) -> Answer {
        let asked = read.key.as_ref().and_then(|k| self.gets.get(k)).copied();
        if read.kind == Get && asked == Some(true) {
            return Answer::Known(true);
        }
        let (none, view) = (Query::default(), read.view);
        let plain = self.queries.get("").unwrap_or(&none);
        let (same, by_plain) = match view {
            View::Plain => (Some(plain), Answer::NotMeasured),
            View::Filter => (
                self.queries.get(&read.filters),
                self.answers_by(plain, view, read, asked),
            ),
            _ => (None, self.answers_by(plain, view, read, asked)),
        };
        match same {
            Some(query) if by_plain != Answer::Known(true) => self.answers_by(query, View::Plain, read, asked),
            _ => by_plain,
        }
    }

    /// What the reads of `query` say of `read`, which has the same filters (`view` [`View::Plain`]) or is a read in `view` after the ones
    /// without a filter. `asked`: [`Cached::gets`] of its key.
    fn answers_by(&self, query: &Query, view: View, read: &Read<K>, asked: Option<bool>) -> Answer {
        let (kind, same) = (read.kind, view == View::Plain);
        if same && (query.own.has(kind) || query.answered_empty(kind)) {
            return Answer::Known(true);
        }
        let three = matches!(kind, Count | FindFirst | FindLast);
        let column = if kind == WholeSet { Set } else { kind } as usize;
        let cell = |earlier| match cells(view, earlier)[column] {
            // Two methods were measured with a view that keeps the row, the same method with one that drops it too.
            _ if !same && !read.found && !(three && earlier == kind) => b'?',
            b'~' if asked == Some(true) => b'+',
            b'~' => b'?',
            cell => cell,
        };
        let earlier: Vec<u8> = query.found().iter().map(cell).collect();
        if !same && (self.at_other_type || earlier.is_empty()) {
            return Answer::NotMeasured;
        }
        if earlier.contains(&b'+') {
            return Answer::Known(true);
        }
        let empty = query.empty == Kinds::default();
        // A read under a lock left nothing for these (the Lock_ cells of "LT CTX Tests" ran before the Read_ cells).
        let locking = !self.locking || (same && !matches!(kind, IsEmpty | Get));
        // What reads with other filters left does not count for a filter read before (FindSetHalf_1000Rows and FindLastAndGet_*: one table).
        let by_filter = same && read.view == View::Filter;
        let filtered = (self.queries.iter()).filter(|(filters, _)| !by_filter && !filters.is_empty());
        let other = filtered.fold(self.other, |all, (_, q)| all.and(q.found()).and(q.empty));
        let other = other == Kinds::default() || (same && three && other.none_but(kind));
        let gets = kind != Get || (self.gets_complete && asked != Some(false));
        match self.complete && !earlier.contains(&b'?') && gets && empty && locking && other {
            true => Answer::Known(false),
            false => Answer::NotMeasured,
        }
    }

    /// The read was made.
    pub fn note(&mut self, read: Read<K>) {
        let three = matches!(read.kind, Count | FindFirst | FindLast);
        let at_type = matches!(read.view, View::Browse | View::Snapshot);
        self.at_other_type |= at_type;
        match read.view {
            View::Locking => return self.locking = true,
            View::Mark | View::Key if three => return self.other.add(read.kind),
            View::RecordRef if self.answers(&read) == Answer::Known(true) => return,
            View::Mark | View::Key | View::RecordRef => return self.other_read(),
            View::Plain | View::Filter | View::Browse | View::Snapshot => (),
        }
        if read.kind == Set && read.found && !at_type {
            // The one it takes the place of comes to no end any more.
            self.queries
                .values_mut()
                .for_each(|q| (q.found, q.set_rows) = (q.found(), 0));
        }
        let query = self.queries.entry(read.filters).or_default();
        if read.found && !at_type && matches!(read.kind, Find | Set) {
            query.own.add(read.kind);
        }
        match (read.kind, read.key) {
            // The Get cells at Browse and Snapshot of "LT CTX Tests" ran before Read_GET_U, whose Get was answered.
            (Get, Some(key)) => {
                self.gets.insert(key, true);
                query.found.add(if read.found { Get } else { Missing });
            }
            (Get, None) => {
                query.found.add(Missing);
                self.gets_complete = false;
            }
            (Set, _) if read.found && !at_type => query.set_rows = 1,
            // Which FindSet or IsEmpty at Browse or Snapshot answers a plain one has no cell.
            (IsEmpty, _) if at_type => self.other_read(),
            (Find, _) if !read.found => self.other_read(),
            (WholeSet, _) if !read.found => query.empty.add(Set),
            (kind, _) if read.found => query.found.add(kind),
            (kind, _) => query.empty.add(kind),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read(kind: Kind, view: View) -> Read<i32> {
        let key = (kind == Get).then_some(1);
        let filters = if view == View::Filter { "F" } else { "" }.to_string();
        Read {
            kind,
            view,
            filters,
            key,
            found: true,
        }
    }

    fn missing() -> Read<i32> {
        Read {
            kind: Get,
            key: Some(99),
            found: false,
            ..read(Get, View::Plain)
        }
    }

    fn after(reads: &[Read<i32>]) -> Cached<i32> {
        let mut c = Cached::new(true);
        reads.iter().for_each(|r| c.note(r.clone()));
        c
    }

    /// `after`, and then another subscriber runs.
    fn later(reads: &[Read<i32>]) -> Cached<i32> {
        let mut c = after(reads);
        c.subscriber_starts();
        c
    }

    /// The pair table, BC 28.5: one row, the earlier read by the test session, the later one by the first subscriber.
    const PAIRS: &str = "
        none R  R  R  R  R  R  R  R  R
        CN   ok ok R  R  R  R  R  R  R
        IE   R  ok R  R  R  R  R  R  R
        GT   R  R  ok R  R  R  R  R  R
        GM   R  R  R  ok R  R  R  R  R
        FF   R  ok R  R  ok R  R  R  R
        FL   R  ok R  R  R  ok R  R  R
        FD   R  ok R  R  R  R  R  R  R
        FN   ok ok R  R  ok R  ok ok ok
        FS   R  ok R  R  R  R  R  R  R";

    #[test]
    fn the_pair_table() {
        let plain = |k| read(k, View::Plain);
        let get = plain(Get);
        let reads = [Count, IsEmpty].map(plain).into_iter().chain([get, missing()]);
        let reads: Vec<_> = reads
            .chain([FindFirst, FindLast, Find, WholeSet, Set].map(plain))
            .collect();
        let lines: Vec<_> = PAIRS.lines().skip(1).collect();
        assert_eq!(lines.len(), 10);
        for (n, line) in lines.iter().enumerate() {
            let cache = later(&reads[n.saturating_sub(1)..n]);
            for (later, cell) in reads.iter().zip(line.split_whitespace().skip(1)) {
                assert_eq!(cache.answers(later), Answer::Known(cell == "ok"), "{line} / {later:?}");
            }
        }
    }

    const THREE: [Kind; 3] = [Count, FindFirst, FindLast];

    #[test]
    fn a_read_of_another_view() {
        let (yes, no) = (Answer::Known(true), Answer::Known(false));
        for kind in THREE {
            let earlier = |v| after(&[read(kind, v)]).answers(&read(kind, View::Plain));
            let later = |v| after(&[read(kind, View::Plain)]).answers(&read(kind, v));
            assert_eq!([View::Browse, View::Snapshot].map(earlier), [yes, yes], "{kind:?}");
            assert_eq!([View::Filter, View::Locking].map(earlier), [no, no], "{kind:?}");
            assert_eq!(
                [View::Browse, View::Snapshot, View::Filter].map(later),
                [yes, no, no],
                "{kind:?}"
            );
            // The same filtered read twice (RowLimit_SameFindFirstTwice). No cell: a filtered read of another method before a plain one.
            // A FindFirst or FindLast at Snapshot of a table nobody read has none either: F_OPEN_SNAP asked for a Count.
            let snapshot = after(&[]).answers(&read(kind, View::Snapshot));
            let count = kind == Count;
            assert_eq!(snapshot, if count { no } else { Answer::NotMeasured }, "{kind:?}");
            let twice = after(&[read(kind, View::Filter)]).answers(&read(kind, View::Filter));
            let mixed = after(&[read(kind, View::Filter)]).answers(&read(IsEmpty, View::Plain));
            assert_eq!([twice, mixed], [yes, Answer::NotMeasured], "{kind:?}");
        }
    }

    #[test]
    fn a_write_between_the_reads() {
        let all = [Count, FindFirst, FindLast, IsEmpty, Set];
        for write in [Write::Insert(2), Write::Modify(1), Write::Delete(1)] {
            for kind in all {
                let mut c = after(&[read(kind, View::Plain)]);
                c.written(&write);
                assert_eq!(
                    c.answers(&read(kind, View::Plain)),
                    Answer::Known(false),
                    "{write:?} {kind:?}"
                );
            }
            let mut c = after(&[read(Get, View::Plain)]);
            c.written(&write);
            let kept = !matches!(write, Write::Modify(1));
            assert_eq!(c.answers(&read(Get, View::Plain)), Answer::Known(kept), "{write:?}");
        }
        let mut c = after(&[missing()]);
        c.written(&Write::Insert(99));
        assert_eq!(c.answers(&missing()), Answer::NotMeasured);
    }

    /// The matrix empties each table with a DeleteAll before its first row: the first Get goes to the database all the same.
    #[test]
    fn a_delete_all_before_the_first_row() {
        let mut c = Cached::new(false);
        c.written(&Write::DeleteAll);
        c.first_row(1);
        assert_eq!(c.answers(&read(Get, View::Plain)), Answer::Known(false));
        // A Get before it, and a read of rows after it, have no cell.
        let mut c = after(&[missing()]);
        c.written(&Write::DeleteAll);
        let asked = [missing(), read(Count, View::Plain)].map(|r| c.answers(&r));
        assert_eq!(asked, [Answer::NotMeasured; 2]);
    }

    /// The first row keeps the Gets asked before it, and knows of them only when it knows every access.
    #[test]
    fn the_first_row_and_the_gets_before_it() {
        let (yes, no) = (Answer::Known(true), Answer::Known(false));
        let mut c = Cached::new(false);
        c.note(missing());
        assert_eq!(c.answers(&read(Count, View::Plain)), Answer::NotMeasured);
        c.first_row(1);
        let asked = [read(Count, View::Plain), read(Get, View::Plain), missing()].map(|r| c.answers(&r));
        assert_eq!(asked, [no, no, yes]);
        let mut c = Cached::new(false);
        c.unexplained();
        c.first_row(1);
        let asked = [read(Count, View::Plain), read(Get, View::Plain)].map(|r| c.answers(&r));
        assert_eq!(asked, [no, Answer::NotMeasured]);
    }

    /// A FindSet on its way to the end, one that never comes there, and the subscriber's own Find and FindSet.
    #[test]
    fn a_find_set_on_its_way_and_the_own_reads() {
        let (yes, no) = (Answer::Known(true), Answer::Known(false));
        let plain = |k| read(k, View::Plain);
        let mut c = after(&[plain(Set)]);
        c.subscriber_starts();
        assert_eq!(c.answers(&plain(Set)), no);
        c.next("", false);
        assert_eq!([Set, IsEmpty].map(|k| c.answers(&plain(k))), [no, yes]);
        let mut left = c.clone();
        c.next("", true);
        assert_eq!([Set, FindLast].map(|k| c.answers(&plain(k))), [yes, no]);
        left.note(plain(Set));
        left.next("", true);
        assert_eq!([Set, FindLast].map(|k| left.answers(&plain(k))), [yes, no]);
        for kind in [Find, Set] {
            let mut c = after(&[plain(kind)]);
            let other = if kind == Find { Set } else { Find };
            assert_eq!([kind, other].map(|k| c.answers(&plain(k))), [yes, no]);
            c.written(&Write::Insert(2));
            assert_eq!(c.answers(&plain(kind)), no);
        }
    }

    /// The state after the earlier plain read `name` of the tables below; `n1024`: a FindSet of 1024 rows read to its end, `half`: one left
    /// after its second row.
    fn earlier(name: &str) -> Cached<i32> {
        let plain = |k| read(k, View::Plain);
        let set = |rows: u32, end: bool| {
            let mut c = after(&[plain(Set)]);
            (1..rows).for_each(|_| c.next("", false));
            end.then(|| c.next("", true));
            c
        };
        let mut c = match name {
            "none" => after(&[]),
            "CN" => after(&[plain(Count)]),
            "IE" => after(&[plain(IsEmpty)]),
            "GT" => after(&[plain(Get)]),
            "GM" => after(&[missing()]),
            "FF" => after(&[plain(FindFirst)]),
            "FL" => after(&[plain(FindLast)]),
            "FD" => after(&[plain(Find)]),
            "FS" => set(1, false),
            "half" => set(2, false),
            rows => set(rows[1..].parse().unwrap(), true),
        };
        c.subscriber_starts();
        c
    }

    /// Checks the lines `earlier cell..` for the later reads in `view`; `~`: answered for the key the earlier Get asked for only.
    fn check(view: View, lines: &str) {
        for line in lines.lines().filter(|l| !l.trim().is_empty()) {
            let mut words = line.split_whitespace();
            let cache = earlier(words.next().unwrap());
            let kinds = [Count, IsEmpty, Get, FindFirst, FindLast, Find, Set];
            for (kind, cell) in kinds.into_iter().zip(words) {
                let ask = |key| {
                    cache.answers(&Read {
                        key,
                        ..read(kind, view)
                    })
                };
                let want = match cell {
                    "+" | "~" => Answer::Known(true),
                    "-" => Answer::Known(false),
                    _ => Answer::NotMeasured,
                };
                let own = (cell == "~" || kind == Get).then_some(1);
                assert_eq!(ask(own), want, "{view:?} {line} / {kind:?}");
                if cell == "~" {
                    let other = (kind == Get).then_some(2);
                    assert_eq!(
                        ask(other),
                        Answer::NotMeasured,
                        "{view:?} {line} / {kind:?} of another row"
                    );
                }
            }
        }
    }

    /// FindSetToEnd_50/100/1000/5000Rows, FindSetHalf_1000Rows, RowLimit_* and FindLastAndGet_* (corpus PR 2939): CN IE GT FF FL FD FS.
    /// The limit is a number of rows, not a size.
    #[test]
    fn a_find_set_of_many_rows() {
        check(
            View::Plain,
            "
            n1    +  +  -  +  -  +  +
            n1024 +  +  -  +  -  +  +
            n1025 +  +  -  -  -  -  -
            n5000 +  +  -  -  -  -  -
            half  -  +  -  -  -  -  -",
        );
    }

    /// The cells of "LT CTX Rows 1000": each reads the one table with its own filter, in the test session and then in the subscriber. What
    /// the reads with the other filters left does not count, and a write ends every one of them.
    #[test]
    fn a_filter_read_before() {
        let by = |filters: &str, kind| Read {
            filters: filters.to_string(),
            ..read(kind, View::Filter)
        };
        let seven = [Count, IsEmpty, Get, FindFirst, FindLast, Find, Set];
        let answers = |c: &Cached<i32>, filters: &str| {
            let asked = seven.map(|k| c.answers(&by(filters, k)));
            asked.map(|a| {
                if a == Answer::Known(true) {
                    '+'
                } else {
                    ['?', '-'][usize::from(a == Answer::Known(false))]
                }
            })
        };
        let line = |c: &Cached<i32>, filters: &str| answers(c, filters).iter().collect::<String>();
        let mut c = after(&[by("804", Set)]);
        c.next("804", false);
        c.next("804", true);
        c.subscriber_starts();
        assert_eq!(line(&c, "804"), "++-+-++");
        // The FindSet with filter 814 is left after its second row; the one with 804 stays read to its end.
        c.note(by("814", Set));
        c.next("814", false);
        c.subscriber_starts();
        assert_eq!([line(&c, "804"), line(&c, "814")], ["++-+-++", "-+-----"]);
        // A filter nobody read, and the table without one, have no cell here.
        assert_eq!(line(&c, "900"), "???????");
        assert_eq!(c.answers(&read(FindFirst, View::Plain)), Answer::NotMeasured);
        // A Next after another FindSet took the place of its own is no read a cell has.
        let mut other = c.clone();
        other.next("804", false);
        assert_eq!(line(&other, "814"), "?+?????");
        c.written(&Write::Insert(2));
        assert_eq!([line(&c, "804"), line(&c, "814")], ["???????", "???????"]);
    }

    /// Mixed_AfterCN/FF/FL/GT/FN_1/_2 and the FILT cells of Table_* and Kind_* (corpus PR 2939): a plain read, then one in another view.
    #[test]
    fn a_plain_read_and_one_in_another_view() {
        check(
            View::Filter,
            "
            none  ?  ?  ?  ?  ?  ?  ?
            CN    -  -  -  -  -  ?  ?
            IE    ?  -  ?  ?  ?  ?  ?
            GT    -  -  ~  ~  ~  ?  ?
            GM    ?  ?  ?  ?  ?  ?  ?
            FF    -  -  -  -  -  ?  ?
            FL    -  -  -  -  -  ?  ?
            FD    ?  ?  ?  ?  ?  ?  ?
            FS    ?  ?  ?  ?  ?  ?  ?
            n1    -  -  -  -  -  ?  ?
            half  ?  ?  ?  ?  ?  ?  ?",
        );
        check(
            View::Mark,
            "
            none  ?  ?  ?  ?  ?  ?  ?
            CN    -  -  -  -  -  ?  ?
            IE    ?  ?  ?  ?  ?  ?  ?
            GT    -  -  ~  -  -  ?  ?
            FF    -  -  -  -  -  ?  ?
            FL    -  -  -  -  -  ?  ?
            FS    ?  ?  ?  ?  ?  ?  ?
            n1    -  -  -  -  -  ?  ?",
        );
        // The caller calls a Count in another key plain.
        check(
            View::Key,
            "
            none  ?  ?  ?  ?  ?  ?  ?
            CN    ?  +  -  -  -  ?  ?
            IE    ?  ?  ?  ?  ?  ?  ?
            GT    ?  -  ~  -  -  ?  ?
            FF    ?  +  -  -  -  ?  ?
            FL    ?  +  -  -  -  ?  ?
            n1    ?  +  -  -  -  ?  ?",
        );
    }

    /// A read that no answer explains needs a table whose every access is known, and the pairs of two methods a view that keeps the row.
    #[test]
    fn a_read_that_starts_needs_every_access() {
        let rows_before = || {
            let mut c = Cached::new(false);
            c.note(read(Count, View::Plain));
            c
        };
        for view in [View::Filter, View::Mark, View::Key, View::Snapshot] {
            assert_eq!(
                rows_before().answers(&read(Count, view)),
                Answer::NotMeasured,
                "{view:?}"
            );
        }
        assert_eq!(rows_before().answers(&read(IsEmpty, View::Key)), Answer::Known(true));
        let none = |kind| Read {
            found: false,
            ..read(kind, View::Filter)
        };
        let asked = [Count, FindFirst].map(|k| after(&[read(Count, View::Plain)]).answers(&none(k)));
        assert_eq!(asked, [Answer::Known(false), Answer::NotMeasured]);
    }

    /// Read_FISEMPTY_U and ReadSame_FISEMPTY_U of "LT CTX Tests": the record's IsEmpty answers the one of a RecordRef, which leaves the cache
    /// as it was. Without an IsEmpty before it, and as the read before a plain one, it has no cell.
    #[test]
    fn an_is_empty_through_a_record_ref() {
        let (plain, by_ref) = (read(IsEmpty, View::Plain), read(IsEmpty, View::RecordRef));
        let count = read(Count, View::Plain);
        let mut c = after(std::slice::from_ref(&plain));
        assert_eq!(c.answers(&by_ref), Answer::Known(true));
        c.note(by_ref.clone());
        assert_eq!(c.answers(&count), Answer::Known(false));
        assert_eq!(after(&[]).answers(&by_ref), Answer::NotMeasured);
        assert_eq!(after(&[by_ref]).answers(&plain), Answer::NotMeasured);
    }

    /// The OWN cells of Table_COMPANY, Table_USER and Table_MEDIA (corpus PR 2939); a read without a filter and a Get of a row have none.
    #[test]
    fn a_table_every_session_reads() {
        let (yes, no) = (Answer::Known(true), Answer::Known(false));
        let mut c = Cached::new(false);
        for kind in [Count, FindFirst, IsEmpty] {
            let by = |filters: String| Read {
                filters,
                ..read(kind, View::Filter)
            };
            let own = by(format!("{kind:?}"));
            assert_eq!(c.answers_shared(&own, true), no, "{kind:?}");
            // An earlier codeunit may have made this read.
            assert_eq!(c.answers_shared(&own, false), Answer::NotMeasured, "{kind:?}");
            let none = Read {
                found: false,
                ..own.clone()
            };
            assert_eq!(c.answers_shared(&none, true), Answer::NotMeasured, "{kind:?}");
            c.note(own.clone());
            assert_eq!(
                [own, by("more".into())].map(|r| c.answers_shared(&r, true)),
                [yes, no],
                "{kind:?}"
            );
        }
        assert_eq!(c.answers_shared(&missing(), true), no);
        assert_eq!(c.answers_shared(&missing(), false), Answer::NotMeasured);
        c.note(missing());
        let filtered = Read {
            view: View::Filter,
            filters: "more".into(),
            ..missing()
        };
        assert_eq!([missing(), filtered].map(|r| c.answers_shared(&r, false)), [yes; 2]);
        let plain = [Count, Get].map(|k| c.answers_shared(&read(k, View::Plain), true));
        assert_eq!(plain, [Answer::NotMeasured; 2]);
        // The OWN cells have no FindSet, Find('-') or FindLast of these tables.
        let unmeasured = [Set, Find, FindLast].map(|k| c.answers_shared(&read(k, View::Filter), true));
        assert_eq!(unmeasured, [Answer::NotMeasured; 3]);
        c.other_read();
        assert_eq!(c.answers_shared(&read(Count, View::Filter), true), Answer::NotMeasured);
    }

    /// The same read of an empty table again, and a table the runner does not know everything of.
    #[test]
    fn an_empty_table_and_an_unexplained_access() {
        for kind in [Count, FindFirst, FindLast, IsEmpty, Set] {
            let none = Read {
                found: false,
                ..read(kind, View::Plain)
            };
            assert_eq!(
                after(std::slice::from_ref(&none)).answers(&none),
                Answer::Known(true),
                "{kind:?}"
            );
            let mut c = after(&[]);
            c.unexplained();
            assert_eq!(c.answers(&none), Answer::NotMeasured, "{kind:?}");
            c.note(none.clone());
            assert_eq!(c.answers(&none), Answer::Known(true), "{kind:?}");
        }
    }

    /// A FindSet through a RecordRef that finds no row, after a plain one that found none, is answered, and only after one.
    #[test]
    fn a_recordref_findset_of_no_row_after_a_plain_one_is_answered() {
        let none = |view| Read {
            found: false,
            ..read(Set, view)
        };
        assert_eq!(after(&[]).answers(&none(View::RecordRef)), Answer::NotMeasured);
        let cache = after(&[none(View::Plain)]);
        assert_eq!(cache.answers(&none(View::RecordRef)), Answer::Known(true));
    }
}
