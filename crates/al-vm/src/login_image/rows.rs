//! The committed rows a login image holds (al-runner issue 8211): the rows the login wrote, apart from the store it
//! started from ([`LoginRows::take`]), and those rows put on a thaw target's store ([`LoginRows::put_on`]).
//!
//! The rows go through their bytes (al-builtins `value_codec`), so the image shares no Blob buffer with the session
//! that goes on to run its tests, and any thread may keep it. al-data finds what differs (`committed_row_changes_from`,
//! which compares pointers first and only the rows that differ by value) and puts whole tables
//! (`with_committed_tables`, which notes their held columns as `from_exported` does): each table the login touched is
//! rebuilt from the target's own rows, the rows the login removed dropped and the rows it wrote put, matched by their
//! encoded keys. The tables a DeleteAll without filters emptied are the image's marks, and every other table keeps its
//! rows and stamp.

use al_builtins::assumptions::HitSet;
use al_builtins::value::Value;
use al_builtins::value_codec::{Reader, decode_row, encode_row, put_u32};
use al_data::memory::{ExportedTable, MemStore, PkStorage};
use std::collections::{BTreeMap, BTreeSet};

/// A table of a store: (company, table object).
type Slot = (String, u32);

/// One table the login changed, encoded.
struct TableRows {
    company: String,
    object: u32,
    /// The store the login started from held no entry for the table: `put` holds every row of it.
    whole: bool,
    pk_storage: PkStorage,
    /// The rows to put: count, then key and row of each.
    put: Vec<u8>,
    /// The rows of `put` that rest on install assumptions: position and set (al-data `TableRows::put_assumed`).
    put_assumed: Vec<(u32, HitSet)>,
    /// The keys of the rows that are gone: count, then each key.
    gone: Vec<u8>,
}

/// The committed rows a login wrote, apart from the store it started from (see the module comment).
pub(super) struct LoginRows {
    tables: Vec<TableRows>,
    /// The tables the start's store held an entry for and the login's store does not.
    gone: Vec<Slot>,
    /// Every table a DeleteAll without filters emptied, as the login left them (`MemStore::committed_marks`).
    emptied: Vec<Slot>,
}

impl LoginRows {
    /// The committed rows of `store` apart from `base`, the store the login started from, whose entries `base_tables`
    /// lists ((company, object, rows) of `Session::base_shape`). Rows are the same when their bytes are. `None` when a
    /// row that differs has no bytes form, or the company copies or the deleted companies differ.
    pub(super) fn take(store: &MemStore, base: &MemStore, base_tables: &[(String, u32, usize)]) -> Option<LoginRows> {
        let (mut x, mut y) = (Vec::new(), Vec::new());
        let mut same = |a: &[Value], b: &[Value]| (bytes(a, &mut x) && bytes(b, &mut y)).then(|| x == y);
        let changes = store.committed_row_changes_from(base, &mut same)?;
        let held: BTreeSet<(&str, u32)> = base_tables.iter().map(|(c, o, _)| (c.as_str(), *o)).collect();
        let mut tables = Vec::with_capacity(changes.tables.len());
        for t in changes.tables {
            let mut put = Vec::new();
            put_u32(&mut put, t.put.len() as u32);
            for (k, r) in &t.put {
                if !encode_row(k, &mut put) || !encode_row(r, &mut put) {
                    return None;
                }
            }
            let mut gone = Vec::new();
            put_u32(&mut gone, t.gone.len() as u32);
            for k in &t.gone {
                if !encode_row(k, &mut gone) {
                    return None;
                }
            }
            tables.push(TableRows {
                whole: !held.contains(&(t.company.as_str(), t.object)),
                company: t.company,
                object: t.object,
                pk_storage: t.pk_storage,
                put,
                put_assumed: t.put_assumed,
                gone,
            });
        }
        Some(LoginRows {
            tables,
            gone: changes.gone,
            emptied: store.committed_marks().emptied,
        })
    }

    /// Puts the rows on `store`, the thaw target's: each table the login changed is rebuilt from `store`'s own rows,
    /// the tables it removed are gone and the emptied marks are the login's. `None`, with `store` unchanged, when the
    /// rows do not read back or `store` holds no entry for a table the login changed row by row.
    pub(super) fn put_on(&self, store: &mut MemStore) -> Option<()> {
        let emptied: BTreeSet<&Slot> = self.emptied.iter().collect();
        let mut tables = Vec::with_capacity(self.tables.len());
        let mut touched: BTreeSet<Slot> = self.gone.iter().cloned().collect();
        for t in &self.tables {
            let slot = (t.company.clone(), t.object);
            let (rows, assumed) = t.rows_on(store)?;
            let table = ExportedTable {
                company: t.company.clone(),
                object: t.object,
                pk_storage: t.pk_storage.clone(),
                rows,
                assumed,
            };
            tables.push((table, emptied.contains(&slot)));
            touched.insert(slot);
        }
        tables.extend(marked_as(store, &self.emptied, &touched)?);
        *store = std::mem::take(store).with_committed_tables(tables, &self.gone);
        Some(())
    }

    /// About how many bytes the rows hold (their encoded rows).
    pub(super) fn size(&self) -> usize {
        self.tables.iter().map(|t| t.put.len() + t.gone.len()).sum()
    }
}

impl TableRows {
    /// The table's rows once the login's changes are put on `store`'s: every row of a `whole` table, else `store`'s
    /// rows without the keys that are gone and with the rows put in place of those with the same key. `None` when the bytes
    /// do not read back, a key has no bytes form, or `store` holds no entry for the table. Each row keeps the install
    /// assumptions it rests on (`ExportedTable::assumed`).
    #[allow(clippy::type_complexity)]
    fn rows_on(&self, store: &MemStore) -> Option<(Vec<(Vec<Value>, Vec<Value>)>, Vec<(u32, HitSet)>)> {
        let mut r = Reader::new(&self.put);
        let mut put = Vec::new();
        for _ in 0..r.u32()? {
            let k = decode_row(&mut r)?;
            put.push((k, decode_row(&mut r)?));
        }
        if !r.is_empty() {
            return None;
        }
        if self.whole {
            return Some((put, self.put_assumed.clone()));
        }
        let mut r = Reader::new(&self.gone);
        let mut gone = BTreeSet::new();
        for _ in 0..r.u32()? {
            gone.insert(key_bytes(&decode_row(&mut r)?)?);
        }
        if !r.is_empty() {
            return None;
        }
        let (current, _) = store.committed_table(&self.company, self.object)?;
        let mut rows = BTreeMap::new();
        for ((k, row), set) in current.rows.into_iter().zip(sets(&current.assumed)) {
            let at = key_bytes(&k)?;
            if !gone.contains(&at) {
                rows.insert(at, (k, row, set));
            }
        }
        for ((k, row), set) in put.into_iter().zip(sets(&self.put_assumed)) {
            rows.insert(key_bytes(&k)?, (k, row, set));
        }
        let mut assumed = Vec::new();
        let rows = (rows.into_values().enumerate())
            .map(|(i, (k, row, set))| {
                if !set.is_none() {
                    assumed.push((i as u32, set));
                }
                (k, row)
            })
            .collect();
        Some((rows, assumed))
    }
}

/// The tables of `store` outside `touched` whose emptied mark is not the one `emptied` gives, each with its rows and
/// that mark: put with `with_committed_tables`, they leave the store's marks as `emptied` lists them. `None` when a
/// table to mark has no entry in `store`.
pub(super) fn marked_as(
    store: &MemStore,
    emptied: &[Slot],
    touched: &BTreeSet<Slot>,
) -> Option<Vec<(ExportedTable, bool)>> {
    let want: BTreeSet<&Slot> = emptied.iter().collect();
    let have = store.committed_marks().emptied;
    let have: BTreeSet<&Slot> = have.iter().collect();
    let mut out = Vec::new();
    for slot in want.symmetric_difference(&have) {
        if touched.contains(*slot) {
            continue;
        }
        let (table, _) = store.committed_table(&slot.0, slot.1)?;
        out.push((table, want.contains(slot)));
    }
    Some(out)
}

/// The set of each row in turn, from the positions and sets of the rows that rest on install assumptions.
fn sets(assumed: &[(u32, HitSet)]) -> impl Iterator<Item = HitSet> + '_ {
    let mut at = assumed.iter().peekable();
    (0u32..).map(move |i| at.next_if(|(p, _)| *p == i).map_or(HitSet::NONE, |&(_, s)| s))
}

/// The bytes of a row (or key) in `buf`; `false` when it holds a value that is not plain.
fn bytes(row: &[Value], buf: &mut Vec<u8>) -> bool {
    buf.clear();
    encode_row(row, buf)
}

/// The bytes of a key, to match keys by; `None` when it holds a value that is not plain.
fn key_bytes(key: &[Value]) -> Option<Vec<u8>> {
    let mut b = Vec::new();
    bytes(key, &mut b).then_some(b)
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_data::Store;
    use al_data::contract::{cx, row, table};
    use al_data::memory::{Backing, Rows};

    /// Three rows of table 7 in company `C`, as test data offers them before anything wrote to the table.
    struct ThreeRows;

    impl Backing for ThreeRows {
        fn company(&self) -> &str {
            "C"
        }
        fn rows(&self, company: &str, object: u32) -> Option<Rows> {
            (company == "C" && object == 7)
                .then(|| Rows::from_rows(&table(), vec![row("A", 1, 1), row("B", 2, 1), row("C", 3, 2)]).ok())
                .flatten()
        }
    }

    /// A login that writes one row of a table the start's store reads from its backing (no entry of its own) leaves
    /// that table with every backing row plus the new one in the image: the image puts the table whole (reviewer of
    /// al-runner PR 9043, finding 1: the backed table must not shrink to the row the login wrote).
    #[test]
    fn a_login_writing_one_row_of_a_backed_table_keeps_every_backing_row() {
        let base = MemStore::default().with_backing(std::rc::Rc::new(ThreeRows));
        let mut store = base.clone();
        store.insert(&cx("C"), &table(), row("D", 4, 1)).unwrap();
        store.commit();
        let rows = LoginRows::take(&store, &base, &[]).expect("plain rows");
        let mut target = base.clone();
        rows.put_on(&mut target).expect("puts");
        assert_eq!(target.count(&cx("C"), &table(), &[]).unwrap(), 4);
    }

    /// The install assumptions a row rests on survive a login image: on a row the login left alone in a table it changed
    /// (rebuilt from the target's rows), and on a row the login modified (put from the image).
    #[test]
    fn a_rows_install_assumptions_survive_the_login_image() {
        use al_builtins::assumptions::{self as a, Assumption, HitBits};
        let (c, t) = (cx("C"), table());
        let mut base = MemStore::default();
        a::carrying(|| {
            a::assume(Assumption::ALL[0]);
            for no in ["A", "B"] {
                base.insert(&c, &t, row(no, 1, 1)).unwrap();
            }
        });
        base.commit();
        let mut store = base.clone();
        store.modify(&c, &t, row("B", 2, 1)).unwrap();
        store.insert(&c, &t, row("D", 4, 1)).unwrap();
        store.commit();
        let held = [("C".to_string(), t.object, 2)];
        let rows = LoginRows::take(&store, &base, &held).expect("plain rows");
        let mut target = base.clone();
        rows.put_on(&mut target).expect("puts");
        let marks = |no: &str| {
            a::clear_hits();
            target.get(&c, &t, &[Value::Code(no.into())]).unwrap();
            a::take_hit_bits()
        };
        let x = HitBits::EMPTY.with(Assumption::ALL[0]);
        assert_eq!((marks("A"), marks("B"), marks("D")), (x, x, HitBits::EMPTY));
    }
}
