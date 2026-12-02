//! The hidden write mark of each stored row (al-runner issue 10020): a number the runtime gives a row when it writes it,
//! which AL code never sees. The runtime reads it to tell whether a row was written since a point in time, without reading
//! the row's SystemRowVersion (an AL value whose rules are the platform's, not a write clock).
//!
//! The runtime hands the store the mark right before the write that stamps the row ([`MemStore::mark_next_write`]), and
//! the Insert, Modify or Rename gives it to the row it wrote, under the key it built; the store drops it when the row
//! leaves its key (Insert, Delete, DeleteAll, Rename, `replace_all`, a deleted company), so a row that a write without
//! a mark puts there reads 0. A company rename or copy takes the rows with their system fields, so it takes their marks.
//! The marks are part of the transaction, like the rows: a commit keeps them, a rollback puts back the committed ones, and
//! a snapshot or clone holds them.
//!
//! The marks come from the session's [`WriteClock`], one per session across all its stores (database, temporary tables,
//! table connections): it moves with every write that stamps a row and every delete, so a reader takes a point in time
//! from it ([`WriteClock::mark`]) and compares a row's mark, or the clock itself, with it later. It is not the
//! SystemRowVersion counter, so the platform's rules for that AL value do not move page code's points in time.
//!
//! A mark is read only by the session whose clock gave it: the marks of a store hold that clock's id, and a store that
//! reaches another session (a baseline carried to the next test codeunit, a SingleInstance codeunit's temporary table
//! moved to the next codeunit's session, a login image) reads 0 there for every row, below any mark the new session
//! holds, as each of its rows was written before that session began. The first mark the new session gives drops them.
//! A store built from bytes or thawed from a frozen store starts without marks.

use super::{Key, MemStore, Slot, slot};
use crate::pmap::PMap;
use crate::{AccessContext, TableDef, Value};
use std::sync::atomic::{AtomicU64, Ordering};

/// The id of the next write clock: each session's clock has its own, so a mark is never read against another's.
static NEXT_CLOCK: AtomicU64 = AtomicU64::new(1);

/// The write marks of a store's rows, by table and primary key, and the clock that gave them.
///
/// A write only appends to `log`; the map `marks` takes the log when something reads a mark, when the store commits or
/// when the log is long ([`RowWrites::settle`]). The map is an ordered tree like the rows, so settling a write costs a
/// descent of the table's key order; a session that writes thousands of rows and reads no mark (the usual test) never pays it.
#[derive(Clone, Default)]
pub(super) struct RowWrites {
    /// The id of the clock that gave the marks (`WriteClock::id`); 0 while there are none.
    clock: u64,
    marks: PMap<Slot, PMap<Key, i64>>,
    /// The changes of the marks since `marks` was settled, oldest first.
    log: Vec<Change>,
}

/// One change of the marks, applied in order by [`RowWrites::settle`].
#[derive(Clone)]
enum Change {
    Set(Slot, Key, i64),
    Drop(Slot, Key),
    DropTable(Slot),
    Carry { from: Slot, to: Slot, moved: bool },
}

/// Changes the log holds before it is settled.
const LOG_LIMIT: usize = 1 << 15;

impl RowWrites {
    /// The row with key `k` of the table in `sl` was written: it holds `mark`, the mark of the write, or no mark (`None`,
    /// a write that stamped nothing).
    pub(super) fn set(&mut self, sl: &Slot, k: Key, mark: Option<RowMark>) {
        let Some(mark) = mark else {
            return self.drop(sl, &k);
        };
        if mark.clock != self.clock {
            *self = RowWrites {
                clock: mark.clock,
                ..RowWrites::default()
            };
        }
        self.push(Change::Set(sl.clone(), k, mark.write));
    }

    /// Whether a row of the table in `sl` may hold a mark.
    pub(super) fn holds(&self, sl: &Slot) -> bool {
        !self.log.is_empty() || self.marks.contains_key(sl)
    }

    /// The row with key `k` of the table in `sl` left its place (or a new row took it).
    pub(super) fn drop(&mut self, sl: &Slot, k: &Key) {
        if self.holds(sl) {
            self.push(Change::Drop(sl.clone(), k.clone()));
        }
    }

    /// Every row of the table in `sl` left its place.
    pub(super) fn drop_table(&mut self, sl: &Slot) {
        if self.holds(sl) {
            self.push(Change::DropTable(sl.clone()));
        }
    }

    /// The rows of the table in `from` now are (also) the rows of the table in `to`, with their system fields: `to`
    /// holds the marks of `from`, and `from` keeps them unless `moved`.
    pub(super) fn carry_table(&mut self, from: &Slot, to: Slot, moved: bool) {
        if self.holds(from) || self.holds(&to) {
            self.push(Change::Carry {
                from: from.clone(),
                to,
                moved,
            });
        }
    }

    fn push(&mut self, change: Change) {
        self.log.push(change);
        if self.log.len() >= LOG_LIMIT {
            self.settle();
        }
    }

    /// Applies the log to the map.
    pub(super) fn settle(&mut self) {
        for change in std::mem::take(&mut self.log) {
            match change {
                Change::Set(sl, k, write) => {
                    if let Some(of_table) = self.marks.get_mut(&sl) {
                        of_table.insert(k, write);
                    } else {
                        let mut of_table = PMap::new();
                        of_table.insert(k, write);
                        self.marks.insert(sl, of_table);
                    }
                }
                Change::Drop(sl, k) => {
                    if let Some(of_table) = self.marks.get_mut(&sl) {
                        of_table.remove(&k);
                    }
                }
                Change::DropTable(sl) => {
                    self.marks.remove(&sl);
                }
                Change::Carry { from, to, moved } => {
                    let of_table = if moved {
                        self.marks.remove(&from)
                    } else {
                        self.marks.get(&from).cloned()
                    };
                    match of_table {
                        Some(m) => {
                            self.marks.insert(to, m);
                        }
                        None => {
                            self.marks.remove(&to);
                        }
                    }
                }
            }
        }
    }
}

/// The mark a write gives a row: the id of the session's clock and its write count of the write.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct RowMark {
    clock: u64,
    write: i64,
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

impl MemStore {
    /// The next Insert, Modify or Rename of this store gives the row it writes the mark `mark` (al-vm `Session::marked`,
    /// right before every write that stamps the row); one that fails drops it. `None`: the write stamped nothing.
    pub fn mark_next_write(&mut self, mark: Option<RowMark>) {
        self.next_row_write = mark;
    }

    /// The write mark of the row of `t` with primary key `pk`, as `clock` reads it: 0 for a row no marked write of
    /// `clock`'s session wrote (and for no row).
    pub fn row_write(&mut self, cx: &AccessContext, t: &TableDef, pk: &[Value], clock: &WriteClock) -> i64 {
        if self.row_writes.clock != clock.id {
            return 0;
        }
        self.row_writes.settle();
        (self.row_writes.marks.get(&slot(cx, t)))
            .and_then(|of_table| of_table.get(&Key::of(t, pk.to_vec())).copied())
            .unwrap_or(0)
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

    // A log that reaches its limit is settled on the way, and a read, a commit and a rollback see every change in order.
    #[test]
    fn a_long_log_settles_and_a_commit_and_a_rollback_keep_the_order_of_the_changes() {
        let (t, cx, mut c) = (table(), cx("C"), WriteClock::default());
        let mut s = MemStore::default();
        s.insert(&cx, &t, row("A", 1, 1)).unwrap();
        for _ in 0..(super::LOG_LIMIT + 3) {
            marked(&mut s, &cx, &t, "A", c.write());
        }
        let last = (super::LOG_LIMIT + 3) as i64;
        assert_eq!(s.row_write(&cx, &t, &pk("A"), &c), last);
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        marked(&mut s, &cx, &t, "B", c.write());
        s.delete(&cx, &t, &pk("B")).unwrap();
        s.insert(&cx, &t, row("B", 1, 1)).unwrap();
        s.commit();
        marked(&mut s, &cx, &t, "A", c.write());
        s.rollback();
        assert_eq!(
            (s.row_write(&cx, &t, &pk("A"), &c), s.row_write(&cx, &t, &pk("B"), &c)),
            (last, 0)
        );
    }
}
