//! The hidden write mark of each stored row (al-runner issue 10020): a number the runtime gives a row when it writes it,
//! which AL code never sees. The runtime reads it to tell whether a row was written since a point in time, without reading
//! the row's SystemRowVersion (an AL value whose rules are the platform's, not a write clock).
//!
//! The mark is stored with the row ([`Stored`], the value of a store's table map), so it is part of every copy of the row:
//! a commit keeps it, a rollback puts back the committed one, a snapshot or clone holds it, a company rename or copy
//! takes it with the row's system fields, and it goes when the row leaves its key (Delete, DeleteAll, a deleted company).
//! The runtime hands the store the mark right before the write that stamps the row ([`MemStore::mark_next_write`]): the
//! Insert or Rename puts it on the row it writes, a Modify replaces the row's mark with it, and a write without a mark
//! puts a row on a key with none (Insert, Rename, `replace_all`) or leaves the mark of the row it modifies.
//!
//! The marks come from the session's [`WriteClock`], one per session across all its stores (database, temporary tables,
//! table connections): it moves with every write that stamps a row and every delete, so a reader takes a point in time
//! from it ([`WriteClock::mark`]) and compares a row's mark, or the clock itself, with it later. It is not the
//! SystemRowVersion counter, so the platform's rules for that AL value do not move page code's points in time.
//!
//! A mark is read only by the session whose clock gave it: each mark holds its clock's id, and a row that reaches another
//! session (a baseline carried to the next test codeunit, a SingleInstance codeunit's temporary table moved to the next
//! codeunit's session, a login image) reads 0 there, below any mark the new session gives, as it was written before that
//! session began. A row built from bytes or from a backing's rows starts without a mark.
//!
//! The row also holds the install assumptions it rests on ([`Stored::assumed`], an interned `HitSet`): a write inside an
//! install routine's carrying scope (al-builtins `assumptions::carrying`, al-vm `Session::carrying_install_hits`) gives
//! the row the assumptions the routine hit so far, a Modify joins them to the row's, a Rename moves them. They travel
//! like the write mark, and also through an export, a frozen store and a login image, which put them back by row
//! position. Every read that returns, counts or meets a row adds them to the reading thread's marks
//! ([`MemStore::note_assumed`]), so a test that reads such a row carries them; a read that finds no row adds nothing.

use super::{Key, MemStore, Table};
use crate::{AccessContext, Row, TableDef, Value};
use al_builtins::assumptions::HitSet;
use std::sync::atomic::{AtomicU64, Ordering};

/// The id of the next write clock: each session's clock has its own, so a mark is never read against another's.
/// 0 is no clock: the mark of a row no marked write wrote ([`RowMark::NONE`]).
static NEXT_CLOCK: AtomicU64 = AtomicU64::new(1);

/// A stored row, its hidden write mark and the install assumptions it rests on: the value of a store's table map. It
/// reads as its row (`Deref`).
#[derive(Clone, Debug)]
pub(super) struct Stored {
    pub(super) row: Row,
    mark: RowMark,
    /// The assumptions the install code that wrote the row had hit ([`carried_set`]); a read of the row adds them
    /// ([`MemStore::note_assumed`]).
    pub(super) assumed: HitSet,
}

impl Stored {
    /// A row on its key without a mark and without assumptions.
    pub(super) fn new(row: Row) -> Stored {
        Stored::with_assumed(row, HitSet::NONE)
    }

    /// A row on its key without a mark, resting on `assumed` (rows read back from an export or a frozen store).
    pub(super) fn with_assumed(row: Row, assumed: HitSet) -> Stored {
        Stored {
            row,
            mark: RowMark::NONE,
            assumed,
        }
    }

    /// The row a write put on its key, with the mark of the write (`None`: no mark), resting on `kept` (the set of the
    /// row a Rename moves) and on what the write carries ([`carried_set`]).
    pub(super) fn marked(row: Row, mark: Option<RowMark>, kept: HitSet) -> Stored {
        Stored {
            row,
            mark: mark.unwrap_or(RowMark::NONE),
            assumed: kept | carried_set(),
        }
    }

    /// The row a Modify wrote over the row `old` reads: the mark of the write, else the mark the old row held (read only
    /// for a write without a mark); the old row's assumptions and those the write carries.
    pub(super) fn modified<'a>(row: Row, mark: Option<RowMark>, old: impl FnOnce() -> Option<&'a Stored>) -> Stored {
        let old = old();
        let mark = mark.or_else(|| old.map(|o| o.mark)).unwrap_or(RowMark::NONE);
        let assumed = old.map_or(HitSet::NONE, |o| o.assumed) | carried_set();
        Stored { row, mark, assumed }
    }
}

/// The install assumptions of the row of `table` on key `k`, if any, reach the reader ([`Stored::add_assumed`];
/// [`MemStore::note_assumed`]; a write that holds the table mutably checks the store's flag first).
pub(super) fn add_assumed(table: &Table, k: &Key) {
    if let Some(s) = table.get(k) {
        s.add_assumed();
    }
}

impl Stored {
    /// This row's install assumptions, if any, reach the reader (`al_builtins::assumptions::marks_reach`: the open value
    /// scope's marks, else this thread's; ADR-086 stage 1).
    pub(super) fn add_assumed(&self) {
        if !self.assumed.is_none() {
            al_builtins::assumptions::marks_reach(self.assumed.bits());
        }
    }
}

/// The assumptions a row written now rests on: the hits of the install routine that writes it
/// (`al_builtins::assumptions::carried`); none outside install code.
pub(super) fn carried_set() -> HitSet {
    HitSet::of(al_builtins::assumptions::carried())
}

impl std::ops::Deref for Stored {
    type Target = Row;
    fn deref(&self) -> &Row {
        &self.row
    }
}

/// A table read as its rows, without their marks.
impl crate::pmap::PMap<Key, Stored> {
    /// The table of `rows`, each on its key without a mark (rows built from bytes, a backing, an export or `replace_all`).
    pub(super) fn of_rows(rows: impl IntoIterator<Item = (Key, Row)>) -> Self {
        rows.into_iter().map(|(k, row)| (k, Stored::new(row))).collect()
    }

    /// The row with key `k`.
    pub(super) fn row(&self, k: &Key) -> Option<&Row> {
        self.get(k).map(|s| &s.row)
    }

    /// The rows in key order.
    pub(super) fn rows(&self) -> impl DoubleEndedIterator<Item = &Row> {
        self.values().map(|s| &s.row)
    }

    /// The keys and rows in key order.
    pub(super) fn keyed_rows(&self) -> impl DoubleEndedIterator<Item = (&Key, &Row)> {
        self.iter().map(|(k, s)| (k, &s.row))
    }

    /// The keys and rows in `r`, in key order.
    pub(super) fn keyed_rows_in<R: std::ops::RangeBounds<Key>>(
        &self,
        r: R,
    ) -> impl DoubleEndedIterator<Item = (&Key, &Row)> {
        self.range(r).map(|(k, s)| (k, &s.row))
    }

    /// The rows in `r`, in key order.
    pub(super) fn rows_in<R: std::ops::RangeBounds<Key>>(&self, r: R) -> impl DoubleEndedIterator<Item = &Row> {
        self.range(r).map(|(_, s)| &s.row)
    }
}

/// The mark a write gives a row: the id of the session's clock and its write count of the write.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct RowMark {
    clock: u64,
    write: i64,
}

impl RowMark {
    /// The mark of a row no marked write wrote: no clock gave it.
    const NONE: RowMark = RowMark { clock: 0, write: 0 };
}

/// The session's write clock: how many writes stamped a row and how many deletes reached a store. A point in time is its
/// [`WriteClock::mark`]; a row's write mark is the clock's write count of the write that stamped it ([`RowMark`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct WriteClock {
    /// This clock's id: a new session's clock takes a new one ([`NEXT_CLOCK`]).
    id: u64,
    writes: i64,
    deletes: u64,
}

impl Default for WriteClock {
    fn default() -> Self {
        WriteClock {
            id: NEXT_CLOCK.fetch_add(1, Ordering::Relaxed),
            writes: 0,
            deletes: 0,
        }
    }
}

impl WriteClock {
    /// A write that stamps a row (or sends a row version): the clock moves on and gives the write its mark.
    pub fn write(&mut self) -> RowMark {
        self.writes += 1;
        self.stamp()
    }

    /// The mark of the write that moved the clock last.
    pub fn stamp(&self) -> RowMark {
        RowMark {
            clock: self.id,
            write: self.writes,
        }
    }

    /// A Delete or DeleteAll that found a row reached a store, or a Truncate ran.
    pub fn delete(&mut self) {
        self.deletes += 1;
    }

    /// The point in time: the writes and the deletes so far.
    pub fn mark(&self) -> (i64, u64) {
        (self.writes, self.deletes)
    }
}

impl crate::pmap::PMap<Key, Stored> {
    /// The table of `rows`, the rows at the positions `assumed` names resting on its sets (the way back from
    /// `assumed_rows`).
    pub(super) fn of_rows_assumed(rows: impl IntoIterator<Item = (Key, Row)>, assumed: &[(u32, HitSet)]) -> Self {
        let mut sets = assumed.iter().peekable();
        (rows.into_iter().enumerate())
            .map(|(i, (k, row))| {
                let set = sets
                    .next_if(|(at, _)| *at as usize == i)
                    .map_or(HitSet::NONE, |&(_, s)| s);
                (k, Stored::with_assumed(row, set))
            })
            .collect()
    }

    /// The position in key order and the set of each row that rests on install assumptions.
    pub(super) fn assumed_rows(&self) -> Vec<(u32, HitSet)> {
        (self.values().enumerate())
            .filter(|(_, s)| !s.assumed.is_none())
            .map(|(i, s)| (u32::try_from(i).expect("fewer than 2^32 rows"), s.assumed))
            .collect()
    }
}

impl MemStore {
    /// Adds the install assumptions of the row of `table` on key `k` to this thread's marks: every read that returns,
    /// counts or meets a row calls it. A store none of whose rows ever rested on one skips the lookup.
    pub(super) fn note_assumed(&self, table: &Table, k: &Key) {
        if self.has_assumed {
            add_assumed(table, k);
        }
    }

    /// [`MemStore::note_assumed`] for every row of `table` (a read that hands back or meets them all).
    pub(super) fn note_all_assumed(&self, table: &Table) {
        if self.has_assumed {
            table.values().for_each(Stored::add_assumed);
        }
    }

    /// [`MemStore::note_assumed`] for the row `row` of `table` (a read that hands back the row, not its key).
    pub(super) fn note_assumed_row(&self, t: &TableDef, table: &Table, row: &Row) {
        if self.has_assumed {
            self.note_assumed(table, &Key::of(t, t.primary_key(row)));
        }
    }

    /// Notes that a row of this store may rest on install assumptions from now on (a write that carried some, or rows read
    /// back with theirs), so reads look them up ([`MemStore::note_assumed`]).
    pub(super) fn note_has_assumed(&mut self, set: HitSet) {
        self.has_assumed |= !set.is_none();
    }

    /// The next Insert, Modify or Rename of this store gives the row it writes the mark `mark` (al-vm `Session::marked`,
    /// right before every write that stamps the row); one that fails drops it. `None`: the write stamped nothing.
    pub fn mark_next_write(&mut self, mark: Option<RowMark>) {
        self.next_row_write = mark;
    }

    /// The write mark of the row of `t` with primary key `pk`, as `clock` reads it: 0 for a row no marked write of
    /// `clock`'s session wrote (and for no row).
    pub fn row_write(&self, cx: &AccessContext, t: &TableDef, pk: &[Value], clock: &WriteClock) -> i64 {
        // A table the store never wrote holds the backing's rows, which have no mark.
        (self.tables.get(&super::slot(cx, t)))
            .and_then(|table| table.get(&super::Key::of(t, pk.to_vec())).map(|s| s.mark))
            .filter(|mark| mark.clock == clock.id)
            .map_or(0, |mark| mark.write)
    }
}

#[cfg(test)]
mod tests {
    use super::{RowMark, WriteClock};
    use crate::contract::{cx, row, table};
    use crate::memory::MemStore;
    use crate::{AccessContext, InsertOutcome, SnapshotStore, Store, TableDef, WriteOutcome};
    use al_builtins::value::Value;

    fn pk(no: &str) -> Vec<Value> {
        vec![Value::Code(no.into())]
    }

    /// A Modify of the row `no` that stamped it with `mark`.
    fn marked(s: &mut MemStore, cx: &AccessContext, t: &TableDef, no: &str, mark: RowMark) {
        s.mark_next_write(Some(mark));
        assert!(matches!(s.modify(cx, t, row(no, 1, 1)), Ok(WriteOutcome::Done)));
    }

    // The Insert that stamped the row gives it the mark; an Insert that fails drops it, so the next write is not marked.
    #[test]
    fn a_marked_insert_marks_its_row_and_a_failed_one_marks_none() {
        let (t, cx, mut c) = (table(), cx("C"), WriteClock::default());
        let mut s = MemStore::default();
        s.mark_next_write(Some(c.write()));
        assert!(matches!(s.insert(&cx, &t, row("A", 1, 1)), Ok(InsertOutcome::Inserted)));
        s.mark_next_write(Some(c.write()));
        assert!(matches!(
            s.insert(&cx, &t, row("A", 1, 1)),
            Ok(InsertOutcome::AlreadyExists)
        ));
        s.modify(&cx, &t, row("A", 2, 1)).unwrap();
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &c), 1);
    }

    #[test]
    fn a_row_keeps_its_mark_through_a_modify_and_loses_it_when_it_leaves_its_key() {
        let (t, cx, mut c) = (table(), cx("C"), WriteClock::default());
        let mut s = MemStore::default();
        s.insert(&cx, &t, row("A", 1, 1)).unwrap();
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &c), 0);
        marked(&mut s, &cx, &t, "A", c.write());
        s.modify(&cx, &t, row("A", 2, 1)).unwrap();
        assert_eq!(
            s.row_write(&cx, &t, &pk("A"), &c),
            1,
            "a Modify without a marked write keeps the mark"
        );
        s.rename(&cx, &t, &pk("A"), row("B", 2, 1)).unwrap();
        assert_eq!(
            (s.row_write(&cx, &t, &pk("A"), &c), s.row_write(&cx, &t, &pk("B"), &c)),
            (0, 0)
        );
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        marked(&mut s, &cx, &t, "B", c.write());
        s.delete(&cx, &t, &pk("B")).unwrap();
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        assert_eq!(
            s.row_write(&cx, &t, &pk("B"), &c),
            0,
            "a new row on the key starts without a mark"
        );
        marked(&mut s, &cx, &t, "B", c.write());
        s.delete_all(&cx, &t, &[]).unwrap();
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        assert_eq!(s.row_write(&cx, &t, &pk("B"), &c), 0, "DeleteAll drops the marks");
    }

    #[test]
    fn the_marks_follow_the_rows_through_commit_rollback_and_snapshot() {
        let (t, cx, mut c) = (table(), cx("C"), WriteClock::default());
        let mut s = MemStore::default();
        s.insert(&cx, &t, row("A", 1, 1)).unwrap();
        marked(&mut s, &cx, &t, "A", c.write());
        s.commit();
        let snap = s.snapshot();
        marked(&mut s, &cx, &t, "A", c.write());
        s.rollback();
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &c), 1);
        marked(&mut s, &cx, &t, "A", c.write());
        s.restore(snap);
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &c), 1);
    }

    // A store that reaches another session (a carried baseline, a moved temporary table) holds marks of the clock of the
    // session that wrote them: the new session's clock reads 0 for each, also after its first mark, and after a rollback
    // that puts the earlier session's committed marks back.
    #[test]
    fn a_mark_reads_0_against_the_clock_of_another_session() {
        let (t, cx, mut earlier, mut later) = (table(), cx("C"), WriteClock::default(), WriteClock::default());
        let mut s = MemStore::default();
        s.insert(&cx, &t, row("A", 1, 1)).unwrap();
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        for _ in 0..5 {
            earlier.write();
        }
        marked(&mut s, &cx, &t, "A", earlier.write());
        s.commit();
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &earlier), 6);
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &later), 0);
        marked(&mut s, &cx, &t, "B", later.write());
        assert_eq!(
            (
                s.row_write(&cx, &t, &pk("A"), &later),
                s.row_write(&cx, &t, &pk("B"), &later)
            ),
            (0, 1)
        );
        s.rollback();
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &later), 0);
    }

    // `replace_all` acts as a DeleteAll and one Insert per row: no row keeps a mark, also on the fast path.
    #[test]
    fn replace_all_drops_the_marks() {
        let (t, cx, mut c) = (table(), cx("C"), WriteClock::default());
        let mut s = MemStore::default();
        s.insert(&cx, &t, row("A", 1, 1)).unwrap();
        marked(&mut s, &cx, &t, "A", c.write());
        s.replace_all(&cx, &t, vec![row("A", 2, 1)]).unwrap();
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &c), 0);
    }

    // A deleted company takes its rows' marks; a renamed or copied company takes its rows with their system fields
    // (`MemStore::copy_company`), so their marks go with them.
    #[test]
    fn company_moves_take_the_marks_with_the_rows() {
        let (t, mut c) = (table(), WriteClock::default());
        let (a, b, d) = (cx("A"), cx("B"), cx("D"));
        let mut s = MemStore::default();
        s.insert(&a, &t, row("X", 1, 1)).unwrap();
        marked(&mut s, &a, &t, "X", c.write());
        s.copy_company("A", "B");
        assert_eq!(
            (s.row_write(&a, &t, &pk("X"), &c), s.row_write(&b, &t, &pk("X"), &c)),
            (1, 1)
        );
        s.rename_company("B", "D");
        assert_eq!(
            (s.row_write(&b, &t, &pk("X"), &c), s.row_write(&d, &t, &pk("X"), &c)),
            (0, 1)
        );
        s.drop_company("D");
        s.copy_company("A", "D");
        s.drop_company("A");
        s.copy_company("D", "A");
        s.drop_company("D");
        s.insert(&d, &t, row("X", 1, 1)).unwrap();
        assert_eq!(
            (s.row_write(&a, &t, &pk("X"), &c), s.row_write(&d, &t, &pk("X"), &c)),
            (1, 0)
        );
    }
}
