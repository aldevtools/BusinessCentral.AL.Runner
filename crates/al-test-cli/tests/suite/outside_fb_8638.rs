//! The corpus probe of al-runner issue 8638 (corpus pull request 1498, open: tests/al-language/pages/background-tasks/
//! BgTaskReadIsolationLock.al, measured on BC 29.1) and the reporter's repro, run here until a bump pins the probe: a page
//! background task's read under ReadCommitted, RepeatableRead or UpdLock of a row the test codeunit wrote waits on the test
//! session's lock and fails (`al-vm` bg_readisolation_lock.rs). The probe and its neighbors are read from the neighbor app
//! tests/neighbors/8638-bg-readisolation-lock. Delete this file and the repro fixture when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{self, BgTaskReadIsolationLock};
use al_test_cli::report::Outcome;
use al_testrun::isolation::TestIsolation;

const PROBE: &str = include_str!("../../../../tests/neighbors/8638-bg-readisolation-lock/src/Probe.al");
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/8638-bg-readisolation-lock/src/Neighbors.al");
const ASSERT: &str = include_str!("../../../../tests/neighbors/8638-bg-readisolation-lock/src/Assert.al");

fn outcomes(src: &str, codeunit: &str, isolation: TestIsolation) -> Vec<(String, Outcome, Vec<Assumption>)> {
    let src = format!("{src}\n{ASSERT}");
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
        isolation,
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

/// The probe's cells that read the row through the lock (BgTaskReadIsolationLock.al:175-205, :220-339).
const CLEAN: [&str; 4] = [
    "ReadUncommittedGet_RowTheTestModified_SeesTheChange",
    "DefaultGet_RowTheTestModified_SeesTheChange",
    "ReadCommittedGet_MissingKey_NotFound",
    "DefaultGet_RowTheTestInsertedAndCommitted_ReadsTheRow",
];

/// Every probe test passes: the eleven lock cells through the assumption, the four others clean.
#[test]
fn issue_8638_probe_cells() {
    let o = outcomes(PROBE, "RL Tests", TestIsolation::Codeunit);
    assert_eq!(o.len(), 15);
    for (name, r, marks) in &o {
        let short = name.trim_start_matches("BgTaskReadIsolation_");
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert_eq!(
            marks.contains(&BgTaskReadIsolationLock),
            !CLEAN.contains(&short),
            "{name}: {marks:?}"
        );
    }
}

/// Under TestIsolation = Function the rows' locks are not measured: the reads under ReadCommitted, RepeatableRead and UpdLock
/// refuse, the others keep their answer.
#[test]
fn issue_8638_probe_under_function_isolation() {
    let o = outcomes(PROBE, "RL Tests", TestIsolation::Function);
    assert_eq!(o.len(), 15);
    for (name, r, _) in &o {
        let short = name.trim_start_matches("BgTaskReadIsolation_");
        if short.starts_with("ReadUncommitted") || short.starts_with("Default") {
            assert_eq!(*r, Outcome::Pass, "{name}");
        } else {
            assert!(
                matches!(r, Outcome::NotRun(w) if w.starts_with("page background task read under ReadIsolation")
                    && w.contains("TestIsolation other than Codeunit")),
                "{name}: {r:?}"
            );
        }
    }
}

/// The reporter's repro passes, flagged.
#[test]
fn issue_8638_repro() {
    let o = outcomes(
        include_str!("../fixtures/outside-fb/Issue8638.al"),
        "Repro Lock Read Tests",
        TestIsolation::Codeunit,
    );
    assert_eq!(o.len(), 1);
    let (name, r, marks) = &o[0];
    assert_eq!(*r, Outcome::Pass, "{name}");
    assert!(marks.contains(&BgTaskReadIsolationLock), "{marks:?}");
}

/// The shapes next to the cells, one refused shape per test codeunit (tests/neighbors/8638-bg-readisolation-lock): each
/// refuses with its own reason.
#[test]
fn issue_8638_refused_neighbors() {
    let src = format!("{PROBE}\n{NEIGHBORS}");
    let refused = [
        ("RL NB Uncaught", "that leaves the worker"),
        ("RL NB FindSet", "FindSet"),
        ("RL NB IsEmpty", "IsEmpty"),
        ("RL NB RepeatableReadFirst", "FindFirst under RepeatableRead"),
        ("RL NB KeyFilter", "a filter on a key field"),
        ("RL NB StatementFirst", "FindFirst as a statement"),
        ("RL NB Delete", "a Delete"),
        ("RL NB RolledBack", "a write rolled back"),
        ("RL NB LockTable", "a LockTable"),
        ("RL NB LockingRead", "a locking read of the test session"),
        ("RL NB Caption", "a Caption other than its name"),
        ("RL NB SecondaryKey", "a key other than the primary key"),
        ("RL NB RecordRef", "through a RecordRef"),
        ("RL NB CodeunitRun", "a write inside a Codeunit.Run"),
        (
            "RL NB Queued RepeatableRead",
            "a row the test session's insert queue still holds, in a form no cell measures",
        ),
        (
            "RL NB Queued And Committed",
            "a row the test session's insert queue still holds, in a form no cell measures",
        ),
    ];
    for (codeunit, why) in refused {
        let o = outcomes(&src, codeunit, TestIsolation::Codeunit);
        assert_eq!(o.len(), 1, "{codeunit}");
        let (name, r, _) = &o[0];
        assert!(
            matches!(r, Outcome::NotRun(w) if w.trim_start_matches("OnRun: ").starts_with("page background task read under ReadIsolation")
                && w.contains(why)),
            "{codeunit}::{name}: {r:?}"
        );
    }
    // The read refused in OnRun: the test after it runs, from what the refused OnRun left, and its result names the
    // refusal (ADR-083 decision 1; main reported it not run).
    let o = outcomes(&src, "RL NB OnRun Written", TestIsolation::Codeunit);
    assert_eq!(o.len(), 1);
    let (name, r, marks) = &o[0];
    assert!(
        matches!(r, Outcome::Fail(w) if w.contains("ran after refused OnRun (OnRun: page background task read under ReadIsolation")
            && w.contains("a test session whose")),
        "{name}: {r:?}"
    );
    assert!(marks.contains(&Assumption::RanAfterRefusedStep), "{name}: {marks:?}");
}

/// A table the test codeunit did not write, and a read under ReadUncommitted, keep main's answer, clean; so does a worker that
/// OnRun starts, before the rows are noted, on a table no write changed.
#[test]
fn issue_8638_kept_neighbors() {
    let src = format!("{PROBE}\n{NEIGHBORS}");
    for (codeunit, tests) in [("RL NB Kept", 3), ("RL NB OnRun Untouched", 1)] {
        let o = outcomes(&src, codeunit, TestIsolation::Codeunit);
        assert_eq!(o.len(), tests, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{codeunit}::{name}");
            assert!(
                !marks.contains(&BgTaskReadIsolationLock),
                "{codeunit}::{name}: {marks:?}"
            );
        }
    }
}

/// A worker that the page's own code starts, and a row an earlier test of the codeunit wrote, wait on the lock as the cells
/// of RL Tests do (BgTaskReadIsolationLock.al:535, :555, :563).
#[test]
fn issue_8638_more_cells() {
    let o = outcomes(PROBE, "RL More Tests", TestIsolation::Codeunit);
    assert_eq!(o.len(), 3);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert_eq!(
            marks.contains(&BgTaskReadIsolationLock),
            !name.ends_with("EarlierTest_InsertsAndCommitsARow"),
            "{name}: {marks:?}"
        );
    }
}

/// A row the test session's insert queue still holds is not in the database and holds no lock: the worker's ReadCommitted Count
/// leaves it out and its Get does not find it, as on BC (BgTaskReadIsolationLock.al:583, :606). They read the view of the store
/// without the queued rows (al-vm `records/insert_buffer.rs`), through both assumptions.
#[test]
fn issue_8638_queued_insert_reads_the_view() {
    for codeunit in ["RL Queue Count Tests", "RL Queue Get Tests"] {
        let o = outcomes(PROBE, codeunit, TestIsolation::Codeunit);
        assert_eq!(o.len(), 1, "{codeunit}");
        let (name, r, marks) = &o[0];
        assert_eq!(*r, Outcome::Pass, "{codeunit}::{name}");
        assert!(
            marks.contains(&BgTaskReadIsolationLock) && marks.contains(&Assumption::BgTaskInsertQueue),
            "{codeunit}::{name}: {marks:?}"
        );
    }
}

/// A write the runtime does not note (the User Property row the platform stores after an Insert of a User, `usertable.rs`), then
/// a queued Insert: the worker's ReadCommitted Get and Count of the table are refused, as the tables changed since the last
/// Commit then hold locks the runtime does not know (`unnoted_tables`). No AL code writes a row of the queued table itself
/// without the runtime noting it.
const UNNOTED_THEN_QUEUED: &str = r#"
codeunit 97577 "RL Unnoted Then Queued"
{
    Subtype = Test;

    var
        Lib: Codeunit "RL More Lib";

    [Test]
    procedure UserRowThenQueuedInsert_ReadCommittedGet()
    begin
        Run('get');
    end;

    [Test]
    procedure UserRowThenQueuedInsert_ReadCommittedCount()
    begin
        Run('count');
    end;

    local procedure Run(Method: Text)
    var
        User: Record User;
        Host: TestPage "RL Task Host";
        Parameters: Dictionary of [Text, Text];
        A: Code[20];
        G: Code[20];
        Seen: Text;
    begin
        G := Lib.NewKey();
        User."User Security ID" := CreateGuid();
        User."User Name" := Lib.NewKey();
        User.Insert();
        A := Lib.NewKey();
        Lib.Queue(A, G, 'queued');
        Host.OpenView();
        if Method = 'get' then
            Parameters := Lib.Parameters('readcommitted', 'get', A)
        else
            Parameters := Lib.Parameters('readcommitted', 'count', G);
        Seen := Lib.Seen(Host.RunPageBackgroundTask(Codeunit::"RL Reader", Parameters, false));
        Error('The worker saw %1.', Seen);
    end;
}

table 2000000120 User
{
    fields
    {
        field(1; "User Security ID"; Guid) { }
        field(2; "User Name"; Code[50]) { }
        field(3; "Full Name"; Text[80]) { }
        field(4; State; Option) { OptionMembers = Enabled,Disabled; }
        field(5; "Expiry Date"; DateTime) { }
        field(7; "Windows Security ID"; Text[119]) { }
        field(8; "Change Password"; Boolean) { }
        field(10; "License Type"; Option) { OptionMembers = "Full User","Limited User","Device Only User","Windows Group","External User"; }
        field(11; "Authentication Email"; Text[250]) { }
        field(14; "Contact Email"; Text[250]) { }
        field(15; "Exchange Identifier"; Text[250]) { }
    }
    keys
    {
        key(PK; "User Security ID") { Clustered = true; }
    }
}

table 2000000121 "User Property"
{
    fields
    {
        field(1; "User Security ID"; Guid) { }
        field(10; "Telemetry User ID"; Guid) { }
    }
    keys
    {
        key(PK; "User Security ID") { Clustered = true; }
    }
}
"#;

#[test]
fn issue_8638_unnoted_write_then_queued_insert_refused() {
    let o = outcomes(
        &format!("{PROBE}\n{UNNOTED_THEN_QUEUED}"),
        "RL Unnoted Then Queued",
        TestIsolation::Codeunit,
    );
    assert_eq!(o.len(), 2);
    for (name, r, _) in &o {
        assert!(
            matches!(r, Outcome::NotRun(w) if w.starts_with("page background task read under ReadIsolation")
                && w.contains("a row the test session's insert queue still holds")),
            "{name}: {r:?}"
        );
    }
}
