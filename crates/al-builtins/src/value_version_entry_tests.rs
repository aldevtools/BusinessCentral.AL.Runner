//! Tests of `VersionEntry`: what a copy of a record shares of its row version and what it holds of its own.

use super::*;

/// The entry the variable's own Get gave it, with a failed Insert and a Delete of its own.
fn own_entry(key: Vec<Value>) -> VersionEntry {
    let mut e = VersionEntry::own(VersionSource {
        version: 7,
        key: key.into(),
        how: VersionHow::Get,
        table_written: TableWritten::Written,
        company: Some("CRONUS".into()),
        tests: 1,
        commits: 2,
        rollbacks: 3,
        writes: [4, 5, 6],
        log: 8,
    });
    let h = e.0.as_mut().expect("an entry");
    (h.failed_inserts, h.deleted) = (1, true);
    e
}

/// Where the entry's key lives, and what the copy holding it has of its own: how it came, its failed Inserts and
/// whether it deleted its row.
fn key_at(e: &VersionEntry) -> *const Value {
    e.0.as_ref().expect("an entry").source.key.as_ptr()
}
fn per_copy(e: &VersionEntry) -> (VersionVia, u32, bool) {
    let s = e.0.as_ref().expect("an entry");
    (s.via, s.failed_inserts, s.deleted)
}

/// A copy of a record (a clone of its state, `:=`, Record.Copy, a by-value parameter, GetTable) shares the source of
/// its row version instead of copying its key and company: a by-value Record argument made two copies of both per
/// call. What a copy holds of its own is still its own: how it came, no failed Insert yet, and the Delete carried.
#[test]
fn a_copy_shares_the_row_version_source() {
    let own = own_entry(vec![Value::Integer(1), Value::Text("K".into())]);
    let cloned = own.clone();
    let by_value = own.carried(VersionVia::ByValue);
    assert_eq!(key_at(&cloned), key_at(&own));
    assert_eq!(key_at(&by_value), key_at(&own));
    assert_eq!(per_copy(&own), (VersionVia::Own, 1, true));
    assert_eq!(per_copy(&cloned), (VersionVia::Cloned, 0, true));
    assert_eq!(per_copy(&by_value), (VersionVia::ByValue, 0, true));
}

/// A copy starts with no failed Insert of its own, but keeps that a copy it was made from had one, through any
/// number of copies (Copilot comment on train PR 9412: the nested-Validate gate reads it).
#[test]
fn a_copy_keeps_a_failed_insert_of_the_copy_it_came_from() {
    let fresh = own_entry(vec![Value::Integer(1)]);
    let before = |e: &VersionEntry| e.0.as_ref().expect("an entry").failed_insert_before_copy;
    let assigned = fresh.carried(VersionVia::Assigned);
    let again = assigned.carried(VersionVia::Assigned);
    // What came through a RecordRef.SetTable stays so in every copy.
    let mut set = fresh.carried(VersionVia::SetTable).carried(VersionVia::Assigned);
    set.now_via(VersionVia::ByValue);
    assert_eq!(per_copy(&set).0, VersionVia::SetTable);
    assert_eq!((before(&fresh), before(&assigned), before(&again)), (false, true, true));
    let mut clean = own_entry(vec![Value::Integer(1)]);
    clean.0.as_mut().expect("an entry").failed_inserts = 0;
    assert!(!before(&clean.carried(VersionVia::Assigned)));
}
