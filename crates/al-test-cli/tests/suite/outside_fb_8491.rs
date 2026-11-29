//! The probe of al-runner issue 8491 (pin pages/background-tasks/BgTaskInsertQueue.al), the reporter's repro and the
//! neighbors, read from the neighbor app tests/neighbors/8491-bg-insert-queue: a page background task's worker does not see
//! the rows the test session's insert queue holds (`al-vm` records/insert_buffer.rs, `hide_queued_from_worker`).

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const PROBE: &str = include_str!("../../../../tests/neighbors/8491-bg-insert-queue/src/Probe.al");
const REPRO: &str = include_str!("../../../../tests/neighbors/8491-bg-insert-queue/src/Repro.al");
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/8491-bg-insert-queue/src/Neighbors.al");

fn outcomes(src: &str, codeunit: &str) -> Vec<(String, Outcome, Vec<Assumption>)> {
    let src = format!("{src}\n{}", include_str!("../fixtures/outside-sc/Assert.al"));
    let l = al_testkit::compile_apps(vec![al_testkit::app(&src)]);
    let engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == codeunit)
        .expect("the codeunit");
    let mut hits = Vec::new();
    let outcomes = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    assert!(!outcomes.is_empty());
    outcomes
        .into_iter()
        .map(|(n, o)| {
            let marks = hits
                .iter()
                .find(|(h, _)| *h == n)
                .map(|(_, m)| m.clone())
                .unwrap_or_default();
            (n, o, marks)
        })
        .collect()
}

/// Every probe test passes clean, also those whose worker runs while the queue holds rows or while the error of an Insert is
/// deferred (BgTaskInsertQueue.al:800, :830, :855, :879).
#[test]
fn issue_8491_probe_cells() {
    let o = outcomes(PROBE, "IQ Tests");
    assert_eq!(o.len(), 34);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(marks.is_empty(), "{name}: {marks:?}");
    }
}

/// The reporter's repro: the task right after the insert does not find the row; after the test read it, it does.
#[test]
fn issue_8491_repro() {
    let o = outcomes(REPRO, "Repro Buf Tests");
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(marks.is_empty(), "{name}: {marks:?}");
    }
}

/// The neighbor app's tests (BC's answer of each, on a local BC 29.1 container, in its comments). (Rows queued under another
/// company value: al-testrun `companies_opt_in.rs`, which runs with two companies.)
#[test]
fn issue_8491_neighbors() {
    let o = outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "IQ Neighbor Tests");
    let get = |name: &str| o.iter().find(|(n, _, _)| n == name).expect("the test");
    let clean = |name: &str| get(name).2.is_empty();
    // A worker's Get while the error is deferred raises nothing and runs on the view; the error comes out at the end of the test.
    for (name, error) in [
        ("DeferredDuplicate_TaskRead", "already exists"),
        ("DeferredDuplicate_TaskGetsTheDuplicatedKey", "already exists"),
        ("DeferredSqlRange_TaskGet", "Cannot write the value 06/15/1753"),
    ] {
        let (_, r, _) = get(name);
        assert!(matches!(r, Outcome::Fail(w) if w.contains(error)), "{name}: {r:?}");
        assert!(clean(name), "{name}");
    }
    for (name, refusal) in [
        (
            "DeferredDuplicate_TaskFindFirst",
            "a read of a page background task's worker of IQ Row while the error of an Insert into it is deferred",
        ),
        (
            "DeferredSqlRangeClosingDate_TaskGet",
            "a read of a page background task's worker of IQ Date Row while the error of an Insert into it is deferred",
        ),
        (
            "Queued_TaskTableRelation",
            "the TableRelation check of IQ Row by a page background task's worker",
        ),
    ] {
        let (_, r, _) = get(name);
        assert!(
            matches!(r, Outcome::NotRun(w) if w.starts_with(refusal)),
            "{name}: {r:?}"
        );
    }
    // A worker's write raises the read-only error before it reads the store.
    assert_eq!(get("Queued_TaskModify").1, Outcome::Pass);
    assert!(clean("Queued_TaskModify"));
    // A duplicate Insert after a FlowField of the test session started the count of five again: no pin measures when its error
    // comes out (BgTaskInsertQueue.al:708 measures the count without a duplicate, Y7407DuplicateInsertBuffer.al the duplicate
    // without the read), so it refuses.
    let (_, r, _) = get("IndirectSend_FifthInsertDuplicateRaises");
    assert!(
        matches!(r, Outcome::NotRun(w) if w.starts_with("a duplicate Insert into IQ Row after a read outside the record methods")),
        "{r:?}"
    );
}
