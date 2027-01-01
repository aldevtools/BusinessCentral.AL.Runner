//! A table whose primary key holds a Code field the database stores as a number keeps the number order of its keys on
//! every way a store is rebuilt: an export and import, a freeze and thaw, a row-change replay (al-runner issue 7618).
//! The order itself is pinned by corpus:"LT Y82 Pk Tests" `PkInt_NumericOrder` (tests/al-language/record/system-fields/).

use super::*;
use crate::contract::{cx, row, table};
use crate::{Scan, Store};

/// The contract table with its key field `No.` stored as an Integer.
fn int_table() -> TableDef {
    let mut t = table();
    t.fields[0].code_storage = CodeStorage::Integer;
    t
}

fn code(s: &str) -> Vec<Value> {
    vec![Value::Code(s.into())]
}

/// A committed store holding the rows 1, 9 and 10 of `int_table`.
fn store() -> MemStore {
    let t = int_table();
    let mut s = MemStore::default();
    for no in ["10", "9", "1"] {
        s.insert(&cx("C"), &t, row(no, 1, 1)).unwrap();
    }
    s.commit();
    s
}

/// The `No.` of every row of the primary key, both ways.
fn order(s: &MemStore) -> (Vec<String>, Vec<String>) {
    let t = int_table();
    let scan = |ascending: bool| {
        let mut out = Vec::new();
        let mut after: Option<Vec<Value>> = None;
        while let Some(r) = s
            .next(
                &cx("C"),
                &t,
                &Scan {
                    key: 0,
                    filters: &[],
                    ascending,
                    after: after.as_deref(),
                },
            )
            .unwrap()
        {
            after = Some(crate::position(&t, 0, &r));
            out.push(match &r[0] {
                Value::Code(c) => c.as_str().to_string(),
                v => format!("{v:?}"),
            });
        }
        out
    };
    (scan(true), scan(false))
}

/// Every read of a key finds its row, and the scans give the number order.
fn assert_number_order(s: &MemStore, how: &str) {
    let t = int_table();
    for no in ["1", "9", "10"] {
        assert!(
            s.committed_get(&cx("C"), &t, &code(no)).is_some(),
            "{how}: committed_get misses {no}"
        );
        assert!(
            s.get(&cx("C"), &t, &code(no)).unwrap().is_some(),
            "{how}: get misses {no}"
        );
    }
    let (up, down) = order(s);
    assert_eq!(up, ["1", "9", "10"], "{how}: ascending");
    assert_eq!(down, ["10", "9", "1"], "{how}: descending");
}

#[test]
fn an_imported_table_keeps_the_number_order_of_its_key() {
    let s = store();
    assert_number_order(&s, "written");
    let back = MemStore::from_exported(s.export_committed().unwrap(), &[], &[]);
    assert_number_order(&back, "from_exported");
    let (one, emptied) = s.committed_table("C", 7).unwrap();
    let replaced = MemStore::default().with_committed_tables(vec![(one, emptied)], &[]);
    assert_number_order(&replaced, "with_committed_tables");
    let thawed = FrozenStore::freeze(&back).unwrap().thaw();
    assert_number_order(&thawed, "thaw");
}

/// A view without some rows (`MemStore::without_rows`, the rows the insert queue holds back from a page background task's worker)
/// counts no access, write or store operation, and leaves the store it was taken from as it was.
#[test]
fn a_view_without_rows_counts_nothing_and_leaves_the_store() {
    let t = int_table();
    let s = store();
    let (ops, accesses, writes) = (store_ops(), s.accesses(), s.writes());
    let view = s.without_rows(&cx("C"), &t, &[code("9")]).unwrap();
    assert_eq!((store_ops(), s.accesses(), s.writes()), (ops, accesses, writes));
    assert_eq!(view.change_counter(), s.change_counter());
    assert!(view.get(&cx("C"), &t, &code("9")).unwrap().is_none());
    assert!(s.get(&cx("C"), &t, &code("9")).unwrap().is_some());
    assert_eq!(order(&view).0, ["1", "10"]);
}

/// The open rows of one table come back over a store that went on without them (al-vm `started_open_change.rs`): a commit
/// keeps them, a rollback goes back to the committed rows, and the other table keeps what was committed meanwhile.
#[test]
fn open_rows_laid_over_a_later_store_commit_and_roll_back() {
    let t = int_table();
    let mut other = int_table();
    other.object = t.object + 1;
    let of = |s: &MemStore, t: &TableDef, no: &str| s.get(&cx("C"), t, &code(no)).unwrap().is_some();
    let mut s = store();
    s.delete(&cx("C"), &t, &code("9")).unwrap();
    s.insert(&cx("C"), &t, row("2", 1, 1)).unwrap();
    let held = s.clone();
    s.rollback();
    s.insert(&cx("C"), &other, row("5", 1, 1)).unwrap();
    s.commit();
    let tables = [t.object].into();
    let seen = |s: &MemStore| (of(s, &t, "9"), of(s, &t, "2"), of(s, &other, "5"));
    assert_eq!(seen(&s), (true, false, true), "before");
    let open = s.with_open_tables(&held, &tables);
    assert_eq!(seen(&open), (false, true, true), "open");
    assert_eq!(open.tables_rolled_back_since(0), tables, "only the held table is open");
    let (mut kept, mut undone) = (open.clone(), open);
    kept.commit();
    kept.rollback();
    assert_eq!(seen(&kept), (false, true, true), "committed");
    undone.rollback();
    assert_eq!(seen(&undone), (true, false, true), "rolled back");
}

// A table marked as written stays marked in every copy of the store: a clone, a frozen store each thread thaws, a store
// rebuilt from its export, through a commit and a later rollback (al-vm `records/op_inner.rs`, al-runner issue 8981).
#[test]
fn a_written_mark_goes_with_every_copy_of_the_store() {
    let rebuild = |s: &MemStore| {
        MemStore::from_exported(s.export_committed().unwrap(), &[], &[]).with_written(&s.committed_written_tables())
    };
    let mut s = store();
    assert!(!s.was_written(7));
    s.note_written(7);
    s.commit();
    s.rollback();
    assert!(s.was_written(7) && s.clone().was_written(7));
    assert!(FrozenStore::freeze(&s).unwrap().thaw().was_written(7));
    let rebuilt = rebuild(&s);
    assert!(rebuilt.was_written(7) && !rebuilt.was_written(8));
    assert!(!rebuilt.same_unshown_marks(&MemStore::default()));
    // A copy takes the committed rows, so it takes the committed mark: a mark set since the last commit is not in it.
    s.note_written(8);
    assert!(!FrozenStore::freeze(&s).unwrap().thaw().was_written(8));
    let rebuilt = rebuild(&s);
    assert!(rebuilt.was_written(7) && !rebuilt.was_written(8));
}

// A rollback undoes the writes since the last commit, and with them their mark and its change stamp (al-runner issue 9277;
// corpus:"LT QU Codeunit A"/QU_C07_AssertErrorAroundCommit, body corpus:"LT QU Probe"/ObserveAssertErrorCommit). A mark committed before stays.
#[test]
fn a_rollback_undoes_a_written_mark_set_since_the_last_commit() {
    let mut s = store();
    let from = s.change_counter();
    s.note_written(7);
    assert!(s.tables_changed_since(from).contains(&7));
    s.rollback();
    assert!(!s.was_written(7));
    assert!(!s.tables_changed_since(from).contains(&7));
    s.note_written(8);
    s.commit();
    s.note_written(7);
    s.rollback();
    assert!(s.was_written(8) && !s.was_written(7));
    assert!(s.tables_changed_since(from).contains(&8));
}

// A write asked of a table counts for `asked_since` in its company only, also one that is only noted, and neither a rollback nor
// a snapshot put back takes it away (al-vm `records/flowfield_place.rs`).
#[test]
fn a_write_asked_of_a_table_outlives_a_rollback_and_a_restore() {
    let (t, a, b) = (int_table(), cx("C"), cx("D"));
    let mut s = store();
    let snapshot = crate::SnapshotStore::snapshot(&s);
    let from = s.moment();
    assert!(!s.asked_since(&a, &t, from));
    s.insert(&b, &t, row("1", 1, 1)).unwrap();
    assert!(s.asked_since(&b, &t, from) && !s.asked_since(&a, &t, from));
    let version = s.change_counter();
    s.note_asked(&a, &t);
    assert!(s.asked_since(&a, &t, from));
    assert_eq!(s.change_counter(), version, "a note is no change of the table");
    s.rollback();
    crate::SnapshotStore::restore(&mut s, snapshot);
    assert!(s.asked_since(&a, &t, from) && s.asked_since(&b, &t, from));
    assert!(!s.asked_since(&a, &t, s.moment()));
}
