//! `MemStore::one_row_added_per_table_from` and `MemStore::write_stamp`: the facts the runner reads of a store that moved on from a
//! baseline (al-vm `Baseline::adds_one_row_per_table_to`, `Session::copy_company_rows`). Logic the corpus cannot reach.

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
fn one_new_row_is_added_and_nothing_else() {
    let (s, b) = after(|s, t| {
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
    });
    assert_eq!(s.one_row_added_per_table_from(&b), Some(true));
}

#[test]
fn no_change_two_rows_a_modify_and_a_delete_are_not_one_added_row() {
    let (s, b) = after(|_, _| {});
    assert_eq!(s.one_row_added_per_table_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.insert(&cx("C"), t, row("Y", 1, 1)).unwrap();
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
    });
    assert_eq!(s.one_row_added_per_table_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.modify(&cx("C"), t, row("A", 2, 1)).unwrap();
    });
    assert_eq!(s.one_row_added_per_table_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.delete(&cx("C"), t, &[Value::Code("A".into())]).unwrap();
    });
    assert_eq!(s.one_row_added_per_table_from(&b), Some(false));
    let (s, b) = after(|s, t| {
        s.insert(&cx("C"), t, row("Z", 1, 1)).unwrap();
        s.modify(&cx("C"), t, row("A", 2, 1)).unwrap();
    });
    assert_eq!(s.one_row_added_per_table_from(&b), Some(false));
}

#[test]
fn the_write_stamp_moves_with_a_write_of_any_company_committed_or_not() {
    let (t, mut s) = (table(), base());
    let w = s.write_stamp();
    s.insert(&cx("C"), &t, row("Z", 1, 1)).unwrap();
    assert_ne!(s.write_stamp(), w, "an open write");
    let w = s.write_stamp();
    s.insert(&cx("D"), &t, row("Y", 1, 1)).unwrap();
    assert_ne!(s.write_stamp(), w, "a write of another company");
    let w = s.write_stamp();
    s.commit();
    assert_ne!(s.write_stamp(), w, "a committed write");
}
