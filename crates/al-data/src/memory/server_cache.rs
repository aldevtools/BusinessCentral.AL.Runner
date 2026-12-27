//! What the server's data cache can answer of one table: the record of the earlier reads ([`Cached`]) and the one rule that says
//! whether it answers a later read ([`Cached::answers`]). A read it cannot answer goes to the database and starts the transaction
//! of an OnCompanyOpen subscriber (corpus PR 2939, assumption `company-open-pending-transaction`). It holds no rows and knows no
//! record variable: the caller (al-vm `started_open.rs`) says which read it was.

use Kind::*;
use std::collections::BTreeMap;

/// A read method, as the cells tell them apart. A `FindSet` is a `Set` until its `Next` came to the end (`WholeSet`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Kind {
    Count,
    IsEmpty,
    Get,
    FindFirst,
    FindLast,
    Find,
    WholeSet,
    Set,
}

/// How the read looked at the table.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum View {
    /// No filter, no mark, the primary key, at UpdateNoLocks. SetLoadFields, a RecordRef, ChangeCompany to the own company, a
    /// Record.LockTable before it and, for a Count, another key change nothing.
    Plain,
    Browse,
    Snapshot,
    /// Filtered, marked, ReadUncommitted, or a FindFirst or FindLast in another key.
    Other,
    /// Under ReadIsolation UpdLock or RepeatableRead.
    Locking,
}

/// One read. `key`: what a Get asked for. `found`: it returned a row, or a Count above 0, or an IsEmpty false.
#[derive(Debug, Clone)]
pub struct Read<K> {
    pub kind: Kind,
    pub view: View,
    pub key: Option<K>,
    pub found: bool,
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
    /// The plain reads that returned a row, and those that did not.
    found: Kinds,
    empty: Kinds,
    /// The reads with [`View::Other`], and whether one was [`View::Locking`].
    other: Kinds,
    locking: bool,
    /// The keys a Get asked for. `false`: a write since then that no cell has.
    gets: BTreeMap<K, bool>,
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
struct Kinds(u8);

impl Kinds {
    fn add(&mut self, kind: Kind) {
        self.0 |= 1 << kind as u8;
    }
    fn has(self, kind: Kind) -> bool {
        self.0 & (1 << kind as u8) != 0
    }
    fn any(self, kinds: &[Kind]) -> bool {
        kinds.iter().any(|k| self.has(*k))
    }
    fn none_but(self, kind: Kind) -> bool {
        self.0 & !(1 << kind as u8) == 0
    }
}

/// The earlier plain reads that answer a later one, of a table with rows: the columns of the pair table. A Get is answered by its
/// own key only.
fn answered_by(later: Kind) -> &'static [Kind] {
    match later {
        Count => &[Count, WholeSet],
        IsEmpty => &[IsEmpty, Count, FindFirst, FindLast, Find, WholeSet, Set],
        Get => &[],
        FindFirst => &[FindFirst, WholeSet],
        FindLast => &[FindLast],
        Find | WholeSet | Set => &[WholeSet],
    }
}

/// The write between two reads.
#[derive(Debug, Clone)]
pub enum Write<K> {
    Insert(K),
    Modify(K),
    Delete(K),
}

impl<K: Ord> Cached<K> {
    /// `complete`: the table took its first row now, so nobody read a row of it before.
    pub fn new(complete: bool) -> Self {
        let (found, empty, other) = Default::default();
        Cached {
            complete,
            found,
            empty,
            other,
            locking: false,
            gets: BTreeMap::new(),
        }
    }

    /// Something no cell covers reached the table.
    pub fn unexplained(&mut self) {
        *self = Self::new(false);
    }

    /// A committed write answers nothing any more, but a Get of a key it did not change, or of the row it deleted.
    pub fn written(&mut self, write: &Write<K>) {
        (self.found, self.empty, self.other, self.locking) = Default::default();
        match write {
            Write::Modify(k) => _ = self.gets.remove(k),
            Write::Insert(k) => _ = self.gets.get_mut(k).map(|sure| *sure = false),
            Write::Delete(_) => (),
        }
    }

    pub fn answers(&self, read: &Read<K>) -> Answer {
        let three = matches!(read.kind, Count | FindFirst | FindLast);
        let same = self.found.has(read.kind);
        match read.view {
            View::Plain => self.answers_plain(read),
            View::Browse if three && same => Answer::Known(true),
            View::Snapshot if three && (same || self.is_untouched()) => Answer::Known(false),
            View::Other if three && same && self.other == Kinds::default() && !self.locking => Answer::Known(false),
            _ => Answer::NotMeasured,
        }
    }

    fn is_untouched(&self) -> bool {
        self.complete && self.empty.0 | self.found.0 | self.other.0 == 0 && !self.locking && self.gets.is_empty()
    }

    fn answers_plain(&self, read: &Read<K>) -> Answer {
        let kind = read.kind;
        let asked = read.key.as_ref().and_then(|k| self.gets.get(k));
        let known = match kind {
            Get => asked == Some(&true),
            _ => self.found.any(answered_by(kind)) || self.answered_empty(kind),
        };
        if known {
            return Answer::Known(true);
        }
        let three = matches!(kind, Count | FindFirst | FindLast);
        let empty = self.empty == Kinds::default();
        // A read under a lock left nothing for these (the Lock_ cells of "LT CTX Tests" ran before the Read_ cells).
        let locking = !self.locking || three || matches!(kind, Find | WholeSet | Set);
        let other = self.other == Kinds::default() || (three && self.other.none_but(kind));
        match self.complete && asked != Some(&false) && empty && locking && other {
            true => Answer::Known(false),
            false => Answer::NotMeasured,
        }
    }

    /// The same read of a table without a row again; after a FindSet also IsEmpty and Count.
    fn answered_empty(&self, kind: Kind) -> bool {
        let kind = if kind == WholeSet { Set } else { kind };
        self.empty.has(kind) || (self.empty.has(Set) && matches!(kind, IsEmpty | Count))
    }

    /// The read was made.
    pub fn note(&mut self, read: Read<K>) {
        let three = matches!(read.kind, Count | FindFirst | FindLast);
        match read.view {
            View::Locking => self.locking = true,
            View::Other if three => self.other.add(read.kind),
            View::Other => self.complete = false,
            View::Plain | View::Browse | View::Snapshot => match (read.kind, read.key) {
                (Get, Some(key)) => _ = self.gets.insert(key, true),
                (Get, None) => self.complete = false,
                (Find, _) if !read.found => self.complete = false,
                (WholeSet, _) if !read.found => self.empty.add(Set),
                (kind, _) if read.found => self.found.add(kind),
                (kind, _) => self.empty.add(kind),
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read(kind: Kind, view: View) -> Read<i32> {
        let key = (kind == Get).then_some(1);
        Read {
            kind,
            view,
            key,
            found: true,
        }
    }

    fn missing() -> Read<i32> {
        Read {
            kind: Get,
            view: View::Plain,
            key: Some(99),
            found: false,
        }
    }

    fn after(reads: &[Read<i32>]) -> Cached<i32> {
        let mut c = Cached::new(true);
        reads.iter().for_each(|r| c.note(r.clone()));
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
            let cache = after(&reads[n.saturating_sub(1)..n]);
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
            assert_eq!([View::Other, View::Locking].map(earlier), [no, no], "{kind:?}");
            assert_eq!(
                [View::Browse, View::Snapshot, View::Other].map(later),
                [yes, no, no],
                "{kind:?}"
            );
            // No cell: the same filtered read twice, and a filtered read of another method before a plain one.
            let twice = after(&[read(kind, View::Other)]).answers(&read(kind, View::Other));
            let mixed = after(&[read(kind, View::Other)]).answers(&read(IsEmpty, View::Plain));
            assert_eq!([twice, mixed], [Answer::NotMeasured; 2], "{kind:?}");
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

    /// The same read of an empty table again, and a table the runner does not know everything of.
    #[test]
    fn an_empty_table_and_an_unexplained_access() {
        for kind in [Count, FindFirst, FindLast, IsEmpty, Set] {
            let none = Read {
                found: false,
                ..read(kind, View::Plain)
            };
            assert_eq!(after(std::slice::from_ref(&none)).answers(&none), Answer::Known(true), "{kind:?}");
            let mut c = after(&[]);
            c.unexplained();
            assert_eq!(c.answers(&none), Answer::NotMeasured, "{kind:?}");
            c.note(none.clone());
            assert_eq!(c.answers(&none), Answer::Known(true), "{kind:?}");
        }
    }
}
