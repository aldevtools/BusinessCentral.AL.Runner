//! A read in an order that rests on assumption `latin-accent-order` carries its mark, whoever compared the texts first
//! (review of al-runner PR 12606). Corpus cases of the order itself: corpus-pr3114:"Filter Collation Letters".

use super::collation_read_tests::{filter, first, names, store, text};
use super::*;
use crate::contract::cx;
use al_builtins::assumptions::{Assumption, clear_hits, marked};
use al_builtins::filter::FilterExpr;

/// Whether `read` carries the mark, on a thread that had none.
fn flagged<T>(read: impl FnOnce() -> T) -> bool {
    clear_hits();
    read();
    marked(Assumption::LatinAccentOrder)
}

/// 80 rows, so that a read in a secondary key uses a kept order; `pair` are the names or the tags of two of them.
fn many(pair: [&str; 2], in_key: usize) -> MemStore {
    let mut rows: Vec<(String, String)> = (0..78).map(|i| (format!("N{i:03}"), format!("T{i:03}"))).collect();
    for (i, p) in pair.iter().enumerate() {
        rows.push(match in_key {
            0 => (p.to_string(), format!("X{i}")),
            _ => (format!("X{i}"), p.to_string()),
        });
    }
    let rows: Vec<(&str, &str)> = rows.iter().map(|(n, t)| (n.as_str(), t.as_str())).collect();
    let mut s = store(&rows, true);
    s.commit();
    s
}

fn installed(s: &MemStore) -> MemStore {
    MemStore::from_exported(s.export_committed().unwrap(), &[], &[])
}

#[test]
fn every_read_of_a_kept_secondary_order_is_flagged() {
    let s = many(["À", "Á"], 1);
    assert!(flagged(|| first(&s, 1, &[])), "the read that sorts");
    assert!(flagged(|| first(&s, 1, &[])), "the read of the kept order");
    let copy = s.snapshot();
    assert!(flagged(|| first(&copy, 1, &[])), "a snapshot shares the kept orders");
}

#[test]
fn a_kept_order_a_write_carried_is_flagged() {
    let mut s = many(["À", "B"], 1);
    assert!(!flagged(|| first(&s, 1, &[])));
    let row = vec![Value::Text("X9".into()), Value::Code("Á".into())];
    s.insert(&cx("C"), &names(), row).unwrap();
    assert!(flagged(|| first(&s, 1, &[])));
}

#[test]
fn the_kept_list_of_a_filtered_scan_is_flagged() {
    let s = many(["À", "Á"], 1);
    let narrow = [filter(0, FilterExpr::Range(Some(text("X0")), Some(text("X1"))))];
    for step in 1..5 {
        assert!(flagged(|| first(&s, 1, &narrow)), "step {step}");
    }
}

#[test]
fn a_primary_order_built_before_the_test_is_flagged() {
    for s in [store(&[("À", "A"), ("Á", "B")], true), many(["À", "Á"], 0)] {
        let mut s = s;
        s.commit();
        assert!(flagged(|| first(&s, 0, &[])), "rows of an earlier write");
        assert!(flagged(|| first(&installed(&s), 0, &[])), "rows of install code");
        let after = installed(&s);
        assert!(
            flagged(|| first(&after, 0, &[])),
            "the baseline was opened before the test"
        );
    }
}

#[test]
fn a_range_over_a_marked_order_is_flagged() {
    let s = installed(&many(["À", "Á"], 0));
    let range = [filter(0, FilterExpr::Range(Some(text("M")), Some(text("Z"))))];
    assert!(flagged(|| s.count(&cx("C"), &names(), &range)));
}

#[test]
fn a_tie_of_two_spellings_is_flagged() {
    let s = store(&[("Straße", "A")], true);
    assert!(flagged(|| s
        .get(&cx("C"), &names(), &[text("Strasse")])
        .unwrap()
        .unwrap()));
    let eq = [filter(0, FilterExpr::Eq(text("Strasse")))];
    assert!(flagged(|| assert_eq!(s.count(&cx("C"), &names(), &eq).unwrap(), 1)));
    let tags = many(["STRAßE", "STRAssE"], 1);
    first(&tags, 1, &[]).unwrap();
    assert!(flagged(|| first(&tags, 1, &[])), "a kept order with only a tie");
}

#[test]
fn a_read_that_rests_on_no_assumed_pair_stays_clean() {
    // `É` alone has the same place with and without the table.
    for key in [0, 1] {
        let s = installed(&many(["É", "E"], key));
        assert!(!flagged(|| first(&s, key, &[])));
        assert!(!flagged(|| first(&s, key, &[])));
    }
    // The pair is in the primary key; the other key, one row by its key and a point filter do not use its order.
    let s = installed(&many(["À", "Á"], 0));
    assert!(!flagged(|| first(&s, 1, &[])));
    assert!(!flagged(|| s.get(&cx("C"), &names(), &[text("N001")])));
    let point = [filter(0, FilterExpr::Eq(text("N001")))];
    assert!(!flagged(|| s.count(&cx("C"), &names(), &point)));
    assert!(!flagged(|| first(&s, 0, &point)));
}

#[test]
fn a_rollback_takes_the_marks_of_its_rows_back() {
    let mut s = many(["À", "B"], 0);
    let row = vec![Value::Text("Á".into()), Value::Code("X9".into())];
    s.insert(&cx("C"), &names(), row).unwrap();
    assert!(flagged(|| first(&s, 0, &[])));
    s.rollback();
    assert!(!flagged(|| first(&s, 0, &[])));
}
