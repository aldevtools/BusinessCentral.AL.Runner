//! `MemStore::tables_with_modified_rows` and `MemStore::company_stamp`: the facts the runner reads of a store that moved on
//! from a baseline (al-vm `Baseline::tables_with_modified_rows`, `Session::copy_company_rows`). Logic the corpus cannot reach.

use super::*;
use crate::contract::{cx, row, table};

/// A committed store holding the rows A and B of table 7 in company C.
fn base() -> MemStore {
    let t = table();
    let mut s = MemStore::default();
    for no in ["A", "B"] {
        s.insert(&cx("C"), &t, row(no, 1, 1)).unwrap();
    }
    s.commit();
    s
}

fn after(change: impl FnOnce(&mut MemStore, &TableDef)) -> (MemStore, MemStore) {
    let b = base();
    let mut s = b.clone();
    change(&mut s, &table());
    s.commit();
    (s, b)
}

/// No table: what [`modified`] answers for a change that modified no row.
const NONE: [u32; 0] = [];

/// The tables with a modified row after `change` ran on [`base`].
fn modified(change: impl FnOnce(&mut MemStore, &TableDef)) -> Vec<u32> {
    let (s, b) = after(change);
    s.tables_with_modified_rows(&b)
        .expect("comparable")
        .into_iter()
        .collect()
}

#[test]
fn new_rows_gone_rows_and_no_change_are_not_modified_rows() {
    assert_eq!(modified(|_, _| {}), NONE);
    assert_eq!(
        modified(|s, t| {
            s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
        }),
        NONE
    );
    let gone = |s: &mut MemStore, t: &TableDef| {
        s.delete(&cx("C"), t, &[Value::Code("A".into())]).unwrap();
    };
    assert_eq!(modified(gone), NONE);
    // A Rename: one key goes, another comes.
    let renamed = |s: &mut MemStore, t: &TableDef| {
        gone(s, t);
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
    };
    assert_eq!(modified(renamed), NONE);
}

#[test]
fn a_modified_row_names_its_table_also_beside_new_and_gone_rows() {
    let modify = |s: &mut MemStore, t: &TableDef| {
        s.modify(&cx("C"), t, row("A", 2, 1)).unwrap();
    };
    assert_eq!(modified(modify), [7]);
    let beside = |s: &mut MemStore, t: &TableDef| {
        modify(s, t);
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
        s.delete(&cx("C"), t, &[Value::Code("B".into())]).unwrap();
    };
    assert_eq!(modified(beside), [7]);
}

#[test]
fn the_company_stamp_moves_with_a_write_of_that_company_only_committed_or_not() {
    let (t, mut s) = (table(), base());
    let (c, other) = (s.company_stamp("C"), s.company_stamp("D"));
    s.insert(&cx("C"), &t, row("Z", 1, 1)).unwrap();
    assert_ne!(s.company_stamp("C"), c, "an open write");
    assert_eq!(s.company_stamp("D"), other);
    s.commit();
    assert_ne!(s.company_stamp("C"), c, "a committed write");
}
