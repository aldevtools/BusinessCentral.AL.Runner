//! The install assumptions a row carries (`row_writes.rs`, [`super::row_writes::carried_set`]): a row written inside
//! `al_builtins::assumptions::carrying` holds the routine's hits, every copy of the store keeps them, and a read that
//! returns, counts or meets the row adds them to the reading thread's marks.

use crate::contract::{cx, row, table};
use crate::memory::MemStore;
use crate::{FieldFilter, InsertOutcome, Scan, SnapshotStore, Store};
use al_builtins::assumptions::{self as a, Assumption, HitBits};
use al_builtins::filter::FilterExpr;
use al_builtins::value::Value;

const X: Assumption = Assumption::FeatureKeyEnabledModify;
const Y: Assumption = Assumption::CodeCoverageSnapshotWhileLogging;

fn pk(no: &str) -> Vec<Value> {
    vec![Value::Code(no.into())]
}

fn x() -> HitBits {
    HitBits::EMPTY.with(X)
}

/// Drops a read's answer: the tests look at the marks the read adds.
fn ignore<T>(_: T) {}

/// The marks `run` adds to this thread.
fn marks_of(run: impl FnOnce()) -> HitBits {
    a::clear_hits();
    run();
    a::take_hit_bits()
}

/// A filter on the Amount field to exactly `n`.
fn amount(n: i32) -> [FieldFilter; 1] {
    [FieldFilter {
        typed_equal_ends: false,
        lang: al_builtins::filter::filter_language(),
        field: 1,
        expr: FilterExpr::Range(Some(Value::Integer(n)), Some(Value::Integer(n))),
        group: 0,
    }]
}

fn scan<'a>(filters: &'a [FieldFilter], after: Option<&'a [Value]>) -> Scan<'a> {
    Scan {
        key: 0,
        filters,
        ascending: true,
        after,
    }
}

/// Row A written before the hit of `X`, row B (Amount 2) after it, in one carrying scope.
fn store() -> MemStore {
    let (t, c) = (table(), cx("C"));
    let mut s = MemStore::default();
    a::clear_hits();
    a::carrying(|| {
        s.insert(&c, &t, row("A", 1, 1)).unwrap();
        a::assume(X);
        s.insert(&c, &t, row("B", 2, 1)).unwrap();
    });
    a::clear_hits();
    s
}

#[test]
fn a_row_written_while_carrying_holds_the_set_and_a_read_of_it_adds_it() {
    let (t, c, s) = (table(), cx("C"), store());
    let read = |f: &dyn Fn(&MemStore)| marks_of(|| f(&s));
    assert_eq!(read(&|s| ignore(s.get(&c, &t, &pk("A")).unwrap())), HitBits::EMPTY);
    assert_eq!(read(&|s| ignore(s.get(&c, &t, &pk("B")).unwrap())), x());
    assert_eq!(
        read(&|s| ignore(s.next(&c, &t, &scan(&[], None)).unwrap())),
        HitBits::EMPTY
    );
    let after_a = pk("A");
    assert_eq!(
        read(&|s| ignore(s.next(&c, &t, &scan(&[], Some(&after_a))).unwrap())),
        x()
    );
    assert_eq!(read(&|s| ignore(s.count(&c, &t, &[]).unwrap())), x());
    assert_eq!(read(&|s| ignore(s.exists(&c, &t, &amount(2)).unwrap())), x());
    assert_eq!(
        read(&|s| ignore(s.exists(&c, &t, &[]).unwrap())),
        HitBits::EMPTY,
        "the first row that passes is A"
    );
}

#[test]
fn a_filter_that_leaves_the_marked_row_out_adds_nothing() {
    let (t, c, s) = (table(), cx("C"), store());
    assert_eq!(
        marks_of(|| assert_eq!(s.count(&c, &t, &amount(1)).unwrap(), 1)),
        HitBits::EMPTY
    );
    let f = amount(1);
    assert_eq!(
        marks_of(|| ignore(s.next(&c, &t, &scan(&f, None)).unwrap())),
        HitBits::EMPTY
    );
    assert_eq!(
        marks_of(|| ignore(s.next(&c, &t, &scan(&f, Some(&pk("A")))).unwrap())),
        HitBits::EMPTY
    );
}

#[test]
fn modify_keeps_and_joins_rename_moves_delete_drops() {
    let (t, c, mut s) = (table(), cx("C"), store());
    let xy = x().with(Y);
    s.modify(&c, &t, row("B", 3, 1)).unwrap();
    assert_eq!(
        marks_of(|| ignore(s.get(&c, &t, &pk("B")).unwrap())),
        x(),
        "a Modify in a test keeps the set"
    );
    a::carrying(|| {
        a::assume(Y);
        s.modify(&c, &t, row("B", 4, 1)).unwrap();
    });
    assert_eq!(
        marks_of(|| ignore(s.get(&c, &t, &pk("B")).unwrap())),
        xy,
        "a Modify while carrying joins"
    );
    assert_eq!(
        marks_of(|| ignore(s.rename(&c, &t, &pk("B"), row("D", 4, 1)).unwrap())),
        xy
    );
    assert_eq!(
        marks_of(|| ignore(s.get(&c, &t, &pk("D")).unwrap())),
        xy,
        "a Rename moves the set"
    );
    let mut met = None;
    assert_eq!(marks_of(|| met = Some(s.insert(&c, &t, row("D", 1, 1)).unwrap())), xy);
    assert!(matches!(met, Some(InsertOutcome::AlreadyExists)));
    assert_eq!(marks_of(|| ignore(s.modify(&c, &t, row("D", 5, 1)).unwrap())), xy);
    assert_eq!(marks_of(|| ignore(s.delete(&c, &t, &pk("D")).unwrap())), xy);
    s.insert(&c, &t, row("D", 1, 1)).unwrap();
    assert_eq!(
        marks_of(|| ignore(s.get(&c, &t, &pk("D")).unwrap())),
        HitBits::EMPTY,
        "Delete drops the set"
    );
    a::carrying(|| {
        a::assume(X);
        s.insert(&c, &t, row("E", 1, 1)).unwrap();
    });
    assert_eq!(marks_of(|| ignore(s.delete_all(&c, &t, &[]).unwrap())), x());
    s.insert(&c, &t, row("E", 1, 1)).unwrap();
    assert_eq!(
        marks_of(|| ignore(s.get(&c, &t, &pk("E")).unwrap())),
        HitBits::EMPTY,
        "DeleteAll drops the set"
    );
}

/// The marks a Get of row B in company `company` of `s` adds.
fn of_b(s: &MemStore, company: &str) -> HitBits {
    marks_of(|| ignore(s.get(&cx(company), &table(), &pk("B")).unwrap()))
}

#[test]
fn the_set_survives_every_copy() {
    let (t, c, mut s) = (table(), cx("C"), store());
    s.commit();
    let snap = s.snapshot();
    a::carrying(|| {
        a::assume(Y);
        s.modify(&c, &t, row("B", 9, 1)).unwrap();
    });
    s.rollback();
    assert_eq!(of_b(&s, "C"), x(), "a rollback puts the committed set back");
    s.delete(&c, &t, &pk("B")).unwrap();
    s.restore(snap);
    assert_eq!(of_b(&s, "C"), x(), "a snapshot holds the set");
    s.copy_company("C", "K");
    assert_eq!((of_b(&s, "C"), of_b(&s, "K")), (x(), x()));
    s.rename_company("K", "R");
    assert_eq!(of_b(&s, "R"), x());
    s.commit();
    let back = MemStore::from_exported(s.export_committed().unwrap(), &[], &[]);
    assert_eq!(of_b(&back, "C"), x(), "the export carries the set");
    let one = s.committed_table("C", t.object).unwrap();
    let mut other = MemStore::default();
    other.insert(&c, &t, row("B", 1, 1)).unwrap();
    other.commit();
    let other = other.with_committed_tables(vec![one], &[]);
    assert_eq!(
        of_b(&other, "C"),
        x(),
        "a table put in from another store keeps the set"
    );
    assert_eq!(
        marks_of(|| ignore(other.get(&c, &t, &pk("A")).unwrap())),
        HitBits::EMPTY
    );
}
