//! What `CurrentTransactionType(X)` does once the transaction has started, and a write at a type that does not write: the
//! open probe of the review of al-runner pull request 8607 (record/TxTypeSetAfterCall.al and
//! session-system/TxTypeFirstTestMethod.al, copied to fixtures/outside-fb/TxTypeSetAfterCallProbe.al and
//! TxTypeFirstTestProbe.al). Every test passes; the cells no corpus case pins carry the mark of the open probe.

use al_sema::workspace::AppKind;
use al_testrun::Outcome;

const PROBE_APP_ID: &str = "7d2e4c1a-8607-4b3e-9f10-2a6b8c9d0e17";

fn run(src: &str, codeunit: &str) -> Vec<(String, Outcome, Vec<&'static str>)> {
    let src = format!(
        "{}\n{}",
        src.replace(
            &format!("\"{codeunit}\"\n{{\n    Subtype = Test;"),
            "T\n{\n    Subtype = Test;"
        ),
        include_str!("../fixtures/outside-sc/Assert.al")
    );
    crate::field_extension_package_ids::run(&[(PROBE_APP_ID, AppKind::Workspace, &src)])
        .into_iter()
        .map(|(n, o, m)| {
            let mut ids: Vec<&'static str> = m.iter().map(|a| a.info().id).collect();
            ids.sort();
            ids.dedup();
            (n, o, ids)
        })
        .collect()
}

const SET_AFTER_START: &str = "transaction-type-set-after-start";
const READ_ONLY: &str = "transaction-type-read-only-writes";

#[test]
fn the_probe_of_sets_after_a_database_call_passes_with_its_marks() {
    let src = include_str!("../fixtures/outside-fb/TxTypeSetAfterCallProbe.al");
    let o = run(src, "TxS Set After Call");
    let want = |n: &str| -> Vec<&str> {
        let no: u32 = n[3..5].parse().unwrap();
        match no {
            // Pinned: UpdateNoLocks then Update and Report (ProbeSystemEnumMembers.al:114-141), Snapshot and Browse
            // (PlTDatabase.al:143-171); Update then Snapshot (TestClearAllTransactionTypeContracts.al:274-286); a set to the
            // type the transaction has after a write. After a read the set to the type it has rests on the open probe.
            1..=5 | 7 | 8 | 35 => vec![],
            6 | 9..=15 => vec![SET_AFTER_START],
            16..=34 => vec![READ_ONLY],
            _ => panic!("{n}"),
        }
    };
    let wrong: Vec<_> = o
        .iter()
        .filter(|(n, r, m)| *r != Outcome::Pass || *m != want(n))
        .collect();
    assert_eq!(o.len(), 35, "{o:#?}");
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn the_probe_of_the_first_test_method_passes_with_its_marks() {
    // The first-test probe reads table 97210 of the other file.
    let src = format!(
        "{}\n{}",
        include_str!("../fixtures/outside-fb/TxTypeFirstTestProbe.al"),
        include_str!("../fixtures/outside-fb/TxTypeSetAfterCallProbe.al")
    );
    let mut wrong = Vec::new();
    let mut n = 0;
    for pre in ["AssertError", "AssertErrorWrite", "Commit"] {
        for ty in ["Update", "Snapshot", "Browse", "Report"] {
            for (name, outcome, marks) in run(&src, &format!("TxF {pre} {ty}")) {
                n += 1;
                // A set after a Commit takes effect as at any test's start, and after a rollback as well
                // (session-system/TxTypeFirstTestMethod.al).
                let want: Vec<&str> = vec![];
                if outcome != Outcome::Pass || marks != want {
                    wrong.push(format!("{pre} {ty} {name}: {outcome:?} {marks:?}, expected {want:?}"));
                }
            }
        }
    }
    assert_eq!(n, 12);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// A test method that sets the type after a Commit and then fails: the next test method starts with the type it left, which
/// no corpus case measures after a failure (TxTypeNextTestMethod.al:22-145 measures only a test before that passed). It runs
/// as main runs it, marked by the queued probe of `transaction-type-carries-to-next-test`.
#[test]
fn a_type_a_failed_test_left_is_marked_where_the_next_test_reads_it() {
    let mut src = String::from("codeunit 97300 T\n{\n    Subtype = Test;\n    TestIsolation = Disabled;\n");
    for (i, ty) in ["Browse", "Snapshot", "Report", "Update"].iter().enumerate() {
        src.push_str(&format!(
            "    [Test]\n    procedure F{i}Fails()\n    begin\n        Commit();\n        CurrentTransactionType(TransactionType::{ty});\n        Error('fails');\n    end;\n\n    [Test]\n    procedure F{i}Reads()\n    begin\n        if CurrentTransactionType() <> TransactionType::{ty} then\n            Error('not carried');\n        CurrentTransactionType(TransactionType::UpdateNoLocks);\n    end;\n\n"
        ));
    }
    src.push_str("}\n");
    let o = run(&src, "T");
    assert_eq!(o.len(), 8, "{o:#?}");
    for (n, r, m) in &o {
        if n.ends_with("Fails") {
            assert!(matches!(r, Outcome::Fail(_)), "{n}: {r:?}");
        } else {
            assert_eq!(
                (r, m.as_slice()),
                (&Outcome::Pass, &["transaction-type-carries-to-next-test"][..]),
                "{n}"
            );
        }
    }
}
