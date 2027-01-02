//! `MemStore::only_rows_added_from` and `MemStore::company_stamp`: the facts the runner reads of a store that moved on from a
//! baseline (al-vm `Baseline::only_adds_rows_to`, `Session::copy_company_rows`). Logic the corpus cannot reach.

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

#[test]
fn one_or_several_new_rows_are_added_and_nothing_else() {
    let (s, b) = after(|s, t| {
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
    });
    assert_eq!(s.only_rows_added_from(&b), Some(true));
    let (s, b) = after(|s, t| {
        s.insert(&cx("C"), t, row("Y", 1, 1)).unwrap();
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
    });
    assert_eq!(s.only_rows_added_from(&b), Some(true));
}

#[test]
fn no_change_a_modify_and_a_delete_are_not_added_rows() {
    let (s, b) = after(|_, _| {});
    assert_eq!(s.only_rows_added_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.modify(&cx("C"), t, row("A", 2, 1)).unwrap();
    });
    assert_eq!(s.only_rows_added_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.delete(&cx("C"), t, &[Value::Code("A".into())]).unwrap();
    });
    assert_eq!(s.only_rows_added_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
        s.modify(&cx("C"), t, row("A", 2, 1)).unwrap();
    });
    assert_eq!(s.only_rows_added_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.insert(&cx("C"), t, row("Y", 1, 1)).unwrap();
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
        s.delete(&cx("C"), t, &[Value::Code("A".into())]).unwrap();
    });
    assert_eq!(s.only_rows_added_from(&b), Some(false));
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
