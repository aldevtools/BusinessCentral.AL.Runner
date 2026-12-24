//! What `CurrentTransactionType(X)` does once the transaction has started, and a write at a type that does not write.
//! fixtures/outside-fb/TxTypeSetAfterCallProbe.al is a copy of the pinned corpus:"TxS Set After Call"; only its cells of a write at
//! a type that does not write are flagged, through `transaction-type-read-only-writes`. TxTypeFirstTestProbe.al is a copy of
//! session-system/TxTypeFirstTestMethod.al; its sets after a rollback are flagged.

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

const READ_ONLY: &str = "transaction-type-read-only-writes";
const ROLLBACK: &str = "first-test-rollback-ends-runner-transaction";

#[test]
fn the_probe_of_sets_after_a_database_call_passes_with_its_marks() {
    let src = include_str!("../fixtures/outside-fb/TxTypeSetAfterCallProbe.al");
    let o = run(src, "TxS Set After Call");
    let want = |n: &str| -> Vec<&str> {
        let no: u32 = n[3..5].parse().unwrap();
        match no {
            // Pinned: corpus:"TxS Set After Call", which holds these cells itself.
            1..=15 | 35 => vec![],
            // Pinned there too; the entry stays for its cells of a Snapshot report.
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
                // A set after a Commit takes effect as at any test's start; after a rollback it rests on the open probe.
                let want: Vec<&str> = if pre == "Commit" { vec![] } else { vec![ROLLBACK] };
                if outcome != Outcome::Pass || marks != want {
                    wrong.push(format!("{pre} {ty} {name}: {outcome:?} {marks:?}, expected {want:?}"));
                }
            }
        }
    }
    assert_eq!(n, 12);
    assert!(wrong.is_empty(), "{wrong:#?}");
}
