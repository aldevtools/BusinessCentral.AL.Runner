//! What `CurrentTransactionType(X)` does once the transaction has started, and a write at a type that does not write.
//! fixtures/outside-fb/TxTypeSetAfterCallProbe.al is a copy of the open probe's file (corpus pull request 2660): the cells of the
//! pinned corpus:"TxS Set After Call" (TxS01 to TxS35) and the same sets after every other kind of call. TxTypeFirstTestProbe.al is a copy of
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

const SET_AFTER: &str = "transaction-type-set-after-start";

/// The tables of the probe's CalcFields and CalcSums cells.
const PARENT_AND_CHILD: &str = r#"
table 60004 "ALT Parent"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(4; "Child Amount"; Decimal) { FieldClass = FlowField; CalcFormula = sum("ALT Child".Amount where("Parent Entry No." = field("Entry No."))); }
    }
    keys { key(PK; "Entry No.") { } }
}
table 60005 "ALT Child"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Parent Entry No."; Integer) { }
        field(4; Amount; Decimal) { }
    }
    keys { key(PK; "Entry No.") { } }
}
"#;

#[test]
fn the_probe_of_sets_after_a_database_call_passes_with_its_marks() {
    let src = format!(
        "{}\n{PARENT_AND_CHILD}",
        include_str!("../fixtures/outside-fb/TxTypeSetAfterCallProbe.al")
    );
    let o = run(&src, "TxS Set After Call");
    assert_eq!(o.len(), 108, "{o:#?}");
    let wanted = |name: &str| -> Option<Vec<&str>> {
        let no: u32 = name[3..].split('_').next().unwrap().parse().unwrap();
        // A second company, which this run does not have.
        if name.contains("OtherCompany") {
            return None;
        }
        Some(match no {
            // Pinned: corpus:"TxS Set After Call" holds these cells.
            1..=15 | 35 => vec![],
            // Pinned with a subscriber of the global triggers in the session (tests/neighbors/9621-read-only-writes); this
            // run has none. TxS87 is the DeleteAll of no row.
            16..=34 | 87 => vec![READ_ONLY],
            // After a write at UpdateNoLocks (even numbers) the answers are main's.
            36..=69 if no % 2 == 0 => vec![],
            // IsolatedStorage.Get notes no database call.
            86 => vec![],
            36..=85 => vec![SET_AFTER],
            // After a LockTable at UpdateNoLocks (`Session::set_after_lock`). At Update, and after a FindSet(true), the sets are
            // refused (TxS103 to TxS105).
            102 => vec!["transaction-type-set-after-locktable"],
            // Other calls at a type that does not write: refused, or (TxS99 to TxS101) not yet raised.
            _ => return None,
        })
    };
    let wrong: Vec<_> = o
        .iter()
        .filter(|(n, r, m)| {
            // The cells of another company are refused here, which marks every test after them.
            let own: Vec<&str> = m.iter().copied().filter(|id| *id != "ran-after-refused-step").collect();
            wanted(n).is_some_and(|w| *r != Outcome::Pass || own != w)
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn the_probe_of_the_first_test_method_passes_with_its_marks() {
    // The first-test probe reads table 97210 of the other file.
    let src = format!(
        "{}\n{}\n{PARENT_AND_CHILD}",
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
