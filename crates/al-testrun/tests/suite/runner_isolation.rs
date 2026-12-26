//! `RunOptions::isolation`: every test codeunit runs under one test runner's `TestIsolation` (`al-runner test --isolation
//! test` and `--isolation disabled`), as a runner codeunit with that property runs the whole suite. Measured by corpus
//! writer SD on BC 27.5, 28.5 and 29.0 (the same on all three) with the isolation probe app under four runners: corpus
//! branch al-runtime-rs-staging-pub-sd, commit 95c66e62 (corpus PR 735), tests/al-language-isolation-probe codeunits
//! 61302-61320. Under such a runner the codeunit's `RequiredTestIsolation` has no effect.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

pub(super) const ROWS: &str = r#"
table 50700 "Row" { fields { field(1; K; Code[30]) { } } keys { key(PK; K) { Clustered = true; } } }
table 50701 "Counter" { fields { field(1; "Entry No."; Integer) { AutoIncrement = true; } field(2; Note; Text[30]) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } } }
codeunit 50702 "Rows"
{
    procedure Put(K: Text) var R: Record "Row"; begin R.K := CopyStr(K, 1, 30); R.Insert(); end;
    procedure Has(K: Text): Boolean var R: Record "Row"; begin exit(R.Get(K)); end;
    procedure Count(): Integer var R: Record "Row"; begin exit(R.Count()); end;
}
"#;

pub(super) fn results(src: &str, isolation: TestIsolation) -> Vec<(u32, String, Outcome, Vec<&'static str>)> {
    results_on(src, isolation, None)
}

/// [`results`] on the BC version `target` (`None`: the newest).
pub(super) fn results_on(
    src: &str,
    isolation: TestIsolation,
    target: Option<&al_version::Target>,
) -> Vec<(u32, String, Outcome, Vec<&'static str>)> {
    let opts = RunOptions {
        isolation: Some(isolation),
        ..Default::default()
    };
    results_with(src, opts, target)
}

/// [`results_on`] with run options.
pub(super) fn results_with(
    src: &str,
    opts: RunOptions,
    target: Option<&al_version::Target>,
) -> Vec<(u32, String, Outcome, Vec<&'static str>)> {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), format!("{ROWS}\n{src}"))],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        target,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    let mut out: Vec<_> = rt
        .results()
        .iter()
        .map(|r| {
            (
                r.codeunit,
                r.test.clone(),
                r.outcome.clone(),
                r.assumptions.iter().map(|a| a.info().id).collect(),
            )
        })
        .collect();
    out.sort_by(|a, b| (a.0, &a.1).cmp(&(b.0, &b.1)));
    out
}

pub(super) fn run(src: &str, isolation: TestIsolation) -> Vec<(u32, String, Outcome)> {
    results(src, isolation)
        .into_iter()
        .map(|(c, t, o, _)| (c, t, o))
        .collect()
}

pub(super) fn outcome<'a>(o: &'a [(u32, String, Outcome)], test: &str) -> &'a Outcome {
    &o.iter()
        .find(|(_, t, _)| t == test)
        .unwrap_or_else(|| panic!("no {test} in {o:?}"))
        .2
}

pub(super) fn fails_with(o: &Outcome, part: &str) -> bool {
    matches!(o, Outcome::Fail(m) if m.contains(part))
}

pub(super) fn not_run(o: &Outcome, part: &str) -> bool {
    matches!(o, Outcome::NotRun(m) if m.contains(part))
}

/// ADR-083 decision 1: a failure after failed test `failed` that left a manual binding this test started with (main's
/// "left a manual event subscription bound"): it stays a failure and its last line names that failed test.
pub(super) fn after_failed(o: &Outcome, failed: &str) -> bool {
    matches!(o, Outcome::Fail(m) if m.contains(&format!("\nran after failed test {failed} (")))
}

// IsolProbeCommit.Codeunit.al:145-166 (C1-C3) and corpus:"LT SD Isol Commit Error" (E2-E5), runner 61300: under
// TestIsolation = Function every test is rolled back, the part before its Commit() too, whether it passes or fails.
const COMMITS: &str = r#"
codeunit 50710 "Commits"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure C1_InsertsCommitsAndInsertsAgain() begin Rows.Put('COMMIT'); Commit(); Rows.Put('AFTER'); end;
    [Test] procedure C2_SeesNothing() begin if Rows.Count() <> 0 then Error('C2 rows: %1', Rows.Count()); end;
    [Test] procedure E2_CommitsThenFails() begin Rows.Put('E2-BEFORE'); Commit(); Rows.Put('E2-AFTER'); Error('E2 fails on purpose after Commit'); end;
    [Test] procedure E3_SeesNothing() begin if Rows.Count() <> 0 then Error('E3 rows: %1', Rows.Count()); end;
}
codeunit 50711 "Commit Reader"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure R1_NextCodeunitSeesNothing() begin if Rows.Count() <> 0 then Error('R1 rows: %1', Rows.Count()); end;
}
"#;

#[test]
fn under_a_function_runner_a_commit_inside_a_test_is_rolled_back() {
    let o = results(COMMITS, TestIsolation::Function);
    let plain: Vec<_> = o.iter().map(|(c, t, x, _)| (*c, t.clone(), x.clone())).collect();
    for t in [
        "C1_InsertsCommitsAndInsertsAgain",
        "C2_SeesNothing",
        "E3_SeesNothing",
        "R1_NextCodeunitSeesNothing",
    ] {
        assert_eq!(outcome(&plain, t), &Outcome::Pass, "{t}: {o:?}");
    }
    assert_eq!(
        outcome(&plain, "E2_CommitsThenFails"),
        &Outcome::Fail("E2 fails on purpose after Commit".into())
    );
    // The probe of corpus writer SD pins it: the test that committed is a clean pass.
    let c1 = o
        .iter()
        .find(|(_, t, _, _)| t == "C1_InsertsCommitsAndInsertsAgain")
        .unwrap();
    assert!(c1.3.is_empty(), "{c1:?}");
}

// corpus:"LT DJ Isol After Rollback" (S1-S9), runner 61300: the rollback after each test undoes an
// IsolatedStorage.Set and a NumberSequence.Insert (S7, S8 and S9 fail on BC); an AutoIncrement counter and the row
// version are not reset (S5, S6 pass).
const AFTER_ROLLBACK: &str = r#"
codeunit 50720 "After Rollback"
{
    Subtype = Test;
    var S1EntryNo: Integer; S1RowVersion: BigInteger; S3Next: BigInteger;
    [Test] procedure S1_InsertsCounterRow() var C: Record "Counter"; begin C.Note := 'S1'; C.Insert(); S1EntryNo := C."Entry No."; S1RowVersion := C.SystemRowVersion; end;
    [Test] procedure S2_SetsIsolatedStorage() begin IsolatedStorage.Set('K', 'V', DataScope::Module); end;
    [Test] procedure S3_InsertsNumberSequence() begin NumberSequence.Insert('SEQ', 1, 1); S3Next := NumberSequence.Next('SEQ'); end;
    [Test] procedure S5_AutoIncrementNotReset() var C: Record "Counter"; begin C.Note := 'S5'; C.Insert(); if C."Entry No." <> S1EntryNo + 1 then Error('S5 entry %1', C."Entry No."); end;
    [Test] procedure S6_RowVersionNotReset() var C: Record "Counter"; begin C.Note := 'S6'; C.Insert(); if C.SystemRowVersion <= S1RowVersion then Error('S6 row version'); end;
    [Test] procedure S7_IsolatedStorageGone() var V: Text; begin if IsolatedStorage.Get('K', DataScope::Module, V) then Error('S7 value %1', V); end;
    [Test] procedure S8_NumberSequenceGone() begin if NumberSequence.Exists('SEQ') then Error('S8 sequence there'); end;
}
"#;

#[test]
fn under_a_function_runner_isolated_storage_and_a_new_number_sequence_are_rolled_back() {
    let o = run(AFTER_ROLLBACK, TestIsolation::Function);
    for (_, t, x) in &o {
        assert_eq!(x, &Outcome::Pass, "{t}: {o:?}");
    }
}

// What the rollback does to a key or a sequence that existed before the test is not measured (the probe changes only
// new ones): the tests after such a change are not run.
#[test]
fn under_a_function_runner_a_change_to_storage_that_existed_before_the_test_is_not_followed() {
    let src = r#"
codeunit 50725 "Old Storage"
{
    Subtype = Test;
    trigger OnRun() begin IsolatedStorage.Set('OLD', 'V', DataScope::Module); NumberSequence.Insert('OLDSEQ', 1, 1); end;
    [Test] procedure A_DeletesTheOldKey() begin IsolatedStorage.Delete('OLD', DataScope::Module); end;
    [Test] procedure B_ReadsIt() begin if not IsolatedStorage.Contains('OLD', DataScope::Module) then Error('gone'); end;
}
codeunit 50726 "Old Sequence"
{
    Subtype = Test;
    trigger OnRun() begin NumberSequence.Insert('OLDSEQ2', 1, 1); end;
    [Test] procedure A_DrawsFromTheOldSequence() begin NumberSequence.Next('OLDSEQ2'); end;
    [Test] procedure B_DrawsAgain() begin if NumberSequence.Next('OLDSEQ2') <> 1 then Error('not reset'); end;
}
"#;
    let o = run(src, TestIsolation::Function);
    assert_eq!(outcome(&o, "A_DeletesTheOldKey"), &Outcome::Pass, "{o:?}");
    assert!(not_run(outcome(&o, "B_ReadsIt"), "not measured"), "{o:?}");
    assert_eq!(outcome(&o, "A_DrawsFromTheOldSequence"), &Outcome::Pass, "{o:?}");
    assert!(not_run(outcome(&o, "B_DrawsAgain"), "not measured"), "{o:?}");
}

// al-runner issue 8002: only a later test that reaches the changed key or sequence is refused, at that call. A test that
// reaches another key or sequence runs (its rollback is pinned: corpus:"LT DJ Isol After Rollback" S7-S9).
#[test]
fn under_a_function_runner_only_a_test_that_reaches_the_changed_key_or_sequence_is_refused() {
    let src = r#"
codeunit 50727 "Old Key Narrow"
{
    Subtype = Test;
    trigger OnRun() begin IsolatedStorage.Set('OLD', 'V', DataScope::Module); IsolatedStorage.Set('OTHER', 'W', DataScope::Module); end;
    [Test] procedure A_ChangesTheOldKey() begin IsolatedStorage.Set('OLD', 'CHANGED', DataScope::Module); end;
    [Test] procedure B_ReadsAnotherKey() var V: Text; begin IsolatedStorage.Get('OTHER', DataScope::Module, V); if V <> 'W' then Error('B %1', V); end;
    [Test] procedure C_ReadsTheOldKey() var V: Text; begin IsolatedStorage.Get('OLD', DataScope::Module, V); end;
    [Test] procedure D_ReadsItWithATrailingSpace() begin if IsolatedStorage.Contains('old ', DataScope::Module) then; end;
    [Test] procedure E_ReadsItInTheCompanyScope() begin if IsolatedStorage.Contains('OLD', DataScope::Company) then Error('E'); end;
}
codeunit 50728 "Old Sequence Narrow"
{
    Subtype = Test;
    trigger OnRun() begin NumberSequence.Insert('OLDSEQ3', 1, 1); NumberSequence.Insert('OTHERSEQ', 5, 1); end;
    [Test] procedure A_RestartsTheOldSequence() begin NumberSequence.Restart('OLDSEQ3', 10); end;
    [Test] procedure B_DrawsFromAnother() begin if NumberSequence.Next('OTHERSEQ') <> 5 then Error('B'); end;
    [Test] procedure C_AsksForTheOldOne() begin if NumberSequence.Exists('OLDSEQ3') then; end;
    [Test] procedure D_InsertsTheOldName() begin NumberSequence.Insert('OldSeq3', 1, 1); end;
}
"#;
    let o = run(src, TestIsolation::Function);
    for t in [
        "A_ChangesTheOldKey",
        "B_ReadsAnotherKey",
        "E_ReadsItInTheCompanyScope",
        "A_RestartsTheOldSequence",
        "B_DrawsFromAnother",
    ] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
    }
    for t in ["C_ReadsTheOldKey", "D_ReadsItWithATrailingSpace"] {
        assert!(
            not_run(outcome(&o, t), "A_ChangesTheOldKey, changed isolated storage key 'OLD'"),
            "{t}: {o:?}"
        );
    }
    for t in ["C_AsksForTheOldOne", "D_InsertsTheOldName"] {
        assert!(
            not_run(
                outcome(&o, t),
                "A_RestartsTheOldSequence, changed number sequence 'OLDSEQ3'"
            ),
            "{t}: {o:?}"
        );
    }
}

// al-runner issue 8002, the reporter's repro unchanged (`--isolation test`): the tests after a change to an existing sequence
// or key that reach neither run.
const REPRO_8002: &str = r#"
codeunit 50643 "R962 Sequence Follow-on"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if not NumberSequence.Exists('R962Seq') then
            NumberSequence.Insert('R962Seq', 1, 1);
    end;

    [Test]
    procedure A_AdvancesAnExistingSequence()
    var
        N: BigInteger;
    begin
        N := NumberSequence.Next('R962Seq');
    end;

    [Test]
    procedure B_DoesNothing() // refused, though it reads nothing
    begin
    end;
}

codeunit 50644 "R962 Storage Follow-on"
{
    Subtype = Test;

    trigger OnRun()
    begin
        IsolatedStorage.Set('R962Key', 'before', DataScope::Module);
    end;

    [Test]
    procedure A_ChangesAnExistingKey()
    begin
        IsolatedStorage.Set('R962Key', 'changed', DataScope::Module);
    end;

    [Test]
    procedure B_DoesNothing() // refused, though it reads nothing
    begin
    end;
}
"#;

#[test]
fn issue_8002_a_later_test_that_reaches_nothing_runs() {
    let o = run(REPRO_8002, TestIsolation::Function);
    assert_eq!(o.len(), 4, "{o:?}");
    for (_, t, x) in &o {
        assert_eq!(x, &Outcome::Pass, "{t}: {o:?}");
    }
}

// The refusals end with the codeunit: a later codeunit that reads the same key and sequence runs.
#[test]
fn under_a_function_runner_the_refusal_of_a_changed_key_ends_with_its_codeunit() {
    let src = r#"
codeunit 50733 "Changes Old"
{
    Subtype = Test;
    trigger OnRun() begin IsolatedStorage.Set('OLD5', 'V', DataScope::Module); NumberSequence.Insert('OLDSEQ5', 1, 1); end;
    [Test] procedure A_ChangesBoth() begin IsolatedStorage.Set('OLD5', 'X', DataScope::Module); NumberSequence.Restart('OLDSEQ5', 9); end;
}
codeunit 50734 "Reads Old Later"
{
    Subtype = Test;
    [Test] procedure R_ReadsBoth() begin if IsolatedStorage.Contains('OLD5', DataScope::Module) then; if NumberSequence.Exists('OLDSEQ5') then; end;
}
"#;
    let o = run(src, TestIsolation::Function);
    assert_eq!(outcome(&o, "A_ChangesBoth"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "R_ReadsBoth"), &Outcome::Pass, "{o:?}");
}

// Under Codeunit isolation a failed test after a change to a sequence that was there when the tests began: only a later
// test that reaches that sequence is refused (al-runner issue 8002); a new sequence's Insert is rolled back with the failed
// test (corpus:"LT DJ Isol After Rollback"/S3_NextOnNumberSequence, corpus:"LT DJ Isol After Rollback"/S4_CounterRowRolledBack, corpus:"LT DJ Isol After Rollback"/S8_NumberSequenceStillExists, corpus:"LT DJ Isol After Rollback"/S9_NumberSequenceNotReset under runner 61301).
#[test]
// A failed test that wrote a row: what it leaves of a sequence it restarted is not measured (corpus PR 1465 measured the
// restart only in a failed test without table access, B3 SqCommitFail.al:1051, failed_test_isolation.rs).
fn under_a_codeunit_runner_only_a_test_that_reaches_the_changed_sequence_after_a_failure_is_refused() {
    let src = r#"
codeunit 50735 "Old Sequence Failed"
{
    Subtype = Test;
    trigger OnRun() begin NumberSequence.Insert('OLDSEQ6', 1, 1); NumberSequence.Insert('OTHERSEQ6', 5, 1); end;
    var Rows: Codeunit "Rows";
    [Test] procedure A_RestartsAndFails() begin NumberSequence.Restart('OLDSEQ6', 10); Rows.Put('A'); Error('A fails on purpose'); end;
    [Test] procedure B_DrawsFromAnother() begin if NumberSequence.Next('OTHERSEQ6') <> 5 then Error('B'); end;
    [Test] procedure C_DrawsFromTheOldOne() begin NumberSequence.Next('OLDSEQ6'); end;
}
"#;
    let o = run(src, TestIsolation::Codeunit);
    assert_eq!(
        outcome(&o, "A_RestartsAndFails"),
        &Outcome::Fail("A fails on purpose".into())
    );
    assert_eq!(outcome(&o, "B_DrawsFromAnother"), &Outcome::Pass, "{o:?}");
    assert!(
        not_run(
            outcome(&o, "C_DrawsFromTheOldOne"),
            "A_RestartsAndFails, failed after number sequence 'OLDSEQ6'"
        ),
        "{o:?}"
    );
}

// al-runner issue 8152, the reporter's repro unchanged (a comment on the issue): a failed test that committed rows keyed by a
// NumberSequence it inserted. Under Codeunit isolation the failed test is undone back to its last Commit()
// (the file header of corpus:"LT SD Isol Commit Error" under runner 61301, E2 corpus:"LT SD Isol Commit Error"/E2_InsertsCommitsInsertsThenFails and E3 corpus:"LT SD Isol Commit Error"/E3_NextTestSeesE2Rows, rows), and the sequence it inserted
// before that Commit() stays: the next insert takes number 3 (corpus PR 1465, cell C4 SqCommitFail.al:130, SqReader.al:75;
// assumption sequence-after-failed-test).
const REPRO_8152: &str = r#"
table 50200 "Repro Sequenced Entry"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Description; Text[50]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }

    trigger OnInsert()
    begin
        if not NumberSequence.Exists('ReproSeq', true) then
            NumberSequence.Insert('ReproSeq', 1, 1, true);
        "Entry No." := NumberSequence.Next('ReproSeq', true);
    end;
}

codeunit 50201 "Repro Seq After Failed Test"
{
    Subtype = Test;

    [Test]
    procedure T1_CommitTwiceThenFail()
    begin
        InsertEntry('committed 1');
        Commit();
        InsertEntry('committed 2');
        Commit();
        Error('deliberate failure after two commits');
    end;

    [Test]
    procedure T2_InsertAfterFailedTest()
    begin
        InsertEntry('after the failed test');
    end;

    local procedure InsertEntry(Description: Text[50])
    var
        ReproSequencedEntry: Record "Repro Sequenced Entry";
    begin
        ReproSequencedEntry.Init();
        ReproSequencedEntry.Description := Description;
        ReproSequencedEntry.Insert(true);
    end;
}

codeunit 50202 "Repro Seq After Passed Test"
{
    Subtype = Test;

    [Test]
    procedure U1_CommitTwice()
    begin
        InsertEntry('committed 1');
        Commit();
        InsertEntry('committed 2');
        Commit();
    end;

    [Test]
    procedure U2_InsertAfterPassedTest()
    begin
        InsertEntry('after the passed test');
    end;

    local procedure InsertEntry(Description: Text[50])
    var
        ReproSequencedEntry: Record "Repro Sequenced Entry";
    begin
        ReproSequencedEntry.Init();
        ReproSequencedEntry.Description := Description;
        ReproSequencedEntry.Insert(true);
    end;
}
"#;

#[test]
fn issue_8152_after_a_failed_test_that_committed_a_new_sequence_the_next_test_continues_it() {
    let flagged = results(REPRO_8152, TestIsolation::Codeunit);
    let t2 = flagged.iter().find(|r| r.1 == "T2_InsertAfterFailedTest").unwrap();
    assert_eq!(
        (&t2.2, t2.3.as_slice()),
        (&Outcome::Pass, ["sequence-after-failed-test"].as_slice()),
        "{flagged:?}"
    );
    let o = run(REPRO_8152, TestIsolation::Codeunit);
    assert_eq!(
        outcome(&o, "T1_CommitTwiceThenFail"),
        &Outcome::Fail("deliberate failure after two commits".into())
    );
    assert_eq!(outcome(&o, "U1_CommitTwice"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "U2_InsertAfterPassedTest"), &Outcome::Pass, "{o:?}");
    // Without a Commit() the failed test takes the new sequence back with its rows (corpus:"LT DJ Isol After Rollback"/S3_NextOnNumberSequence, corpus:"LT DJ Isol After Rollback"/S4_CounterRowRolledBack,
    // corpus:"LT DJ Isol After Rollback"/S8_NumberSequenceStillExists, corpus:"LT DJ Isol After Rollback"/S9_NumberSequenceNotReset under runner 61301): main's result, the next test inserts entry 1 again and passes.
    let uncommitted = REPRO_8152.replace(
        "        Commit();\n        InsertEntry('committed 2');\n        Commit();\n        Error",
        "        InsertEntry('committed 2');\n        Error",
    );
    assert_ne!(uncommitted, REPRO_8152);
    let o = run(&uncommitted, TestIsolation::Codeunit);
    assert_eq!(outcome(&o, "T2_InsertAfterFailedTest"), &Outcome::Pass, "{o:?}");
}

// A failed test after an earlier test was refused: its failure is reported with the refused test named (ADR-083 decision
// 1), and its body ended with an AL error, so the sequences it deleted or restarted stay refused for the later tests
// (review of al-runner issue 8002, round one).
#[test]
fn under_a_codeunit_runner_a_failure_after_a_refused_test_still_marks_the_sequences_it_changed() {
    let src = r#"
codeunit 50736 "Untrusted Failure"
{
    Subtype = Test;
    trigger OnRun() begin NumberSequence.Insert('CS1', 1, 1); NumberSequence.Insert('CS2', 1, 1); NumberSequence.Insert('CS3', 1, 1); end;
    var Rows: Codeunit "Rows";
    [Test] procedure T01_RestartFails() begin NumberSequence.Restart('CS1', 7); Rows.Put('T01'); Error('boom'); end;
    [Test] procedure T02_NextRefused() begin if NumberSequence.Next('CS1') = 0 then; end;
    [Test] procedure T03_DeleteFails() begin NumberSequence.Delete('CS2'); NumberSequence.Restart('CS3', 40); Error('boom'); end;
    [Test] procedure T04_DeletedGone() begin if NumberSequence.Exists('CS2') then Error('exists'); end;
    [Test] procedure T05_RestartedNext() begin if NumberSequence.Next('CS3') <> 40 then Error('not 40'); end;
}
"#;
    let o = run(src, TestIsolation::Codeunit);
    assert_eq!(outcome(&o, "T01_RestartFails"), &Outcome::Fail("boom".into()), "{o:?}");
    assert!(
        not_run(
            outcome(&o, "T02_NextRefused"),
            "T01_RestartFails, failed after number sequence 'CS1'"
        ),
        "{o:?}"
    );
    assert!(
        matches!(outcome(&o, "T03_DeleteFails"), Outcome::Fail(m) if m.starts_with("boom\nran after refused test T02_NextRefused (")),
        "{o:?}"
    );
    assert!(
        not_run(
            outcome(&o, "T04_DeletedGone"),
            "T03_DeleteFails, failed after number sequence 'CS2'"
        ),
        "{o:?}"
    );
    assert!(
        not_run(
            outcome(&o, "T05_RestartedNext"),
            "T03_DeleteFails, failed after number sequence 'CS3'"
        ),
        "{o:?}"
    );
}

// corpus:"LT DJ Isol Writer"/OnRun, corpus:"LT DJ Isol Writer"/W1_InsertsPassRow, corpus:"LT DJ Isol Writer"/W2_InsertsFailRowThenFailsOnPurpose, corpus:"LT DJ Isol Writer"/W3_PassRowStillThere, corpus:"LT DJ Isol Writer"/W4_FailRowRolledBack, corpus:"LT DJ Isol Writer"/W5_OnRunRowStillThere (W1-W5) and corpus:"LT DJ Isol Reader"/R1_WriterOnRunRowKept, corpus:"LT DJ Isol Reader"/R2_WriterPassRowKept, corpus:"LT DJ Isol Reader"/R3_WriterFailRowGone (R1-R3), corpus:"LT SD Isol Commit Error"
// corpus:"LT SD Isol Commit Error" (E1-E5) and corpus:"LT SD Isol Commit Reader"/R1_NextCodeunitSeesRowsOfCommitError (R1), runners 61304 (Disabled) and 61305 (no property): nothing
// is rolled back but a failed test's writes since its last Commit(); the next codeunit (a higher id) sees the rest.
const DISABLED: &str = r#"
codeunit 50730 "Writer"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    trigger OnRun() begin Rows.Put('W-ONRUN'); end;
    [Test] procedure W1_InsertsPassRow() begin Rows.Put('W-PASS'); end;
    [Test] procedure W2_InsertsFailRowThenFails() begin Rows.Put('W-FAIL'); Error('W2 fails on purpose after inserting W-FAIL'); end;
    [Test] procedure W3_PassRowStillThere() begin if not Rows.Has('W-PASS') then Error('W3: W-PASS gone'); end;
    [Test] procedure W4_FailRowRolledBack() begin if Rows.Has('W-FAIL') then Error('W4: W-FAIL kept'); end;
    [Test] procedure W5_OnRunRowStillThere() begin if not Rows.Has('W-ONRUN') then Error('W5: W-ONRUN gone'); end;
}
codeunit 50731 "Commit Error"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    var Rows: Codeunit "Rows";
    [Test] procedure E2_CommitsThenFails() begin Rows.Put('E2-BEFORE'); Commit(); Rows.Put('E2-AFTER'); Error('E2 fails on purpose after Commit'); end;
    [Test] procedure E3_SeesTheCommittedRow() begin if not Rows.Has('E2-BEFORE') or Rows.Has('E2-AFTER') then Error('E3'); end;
    [Test] procedure E4_CommitsAndPasses() begin Rows.Put('E4-COMMITTED'); Commit(); Rows.Put('E4-OPEN'); end;
}
codeunit 50732 "Reader"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure R1_SeesWhatStayed()
    begin
        if not (Rows.Has('W-ONRUN') and Rows.Has('W-PASS') and Rows.Has('E2-BEFORE') and Rows.Has('E4-COMMITTED') and Rows.Has('E4-OPEN')) then
            Error('R1: a row is gone');
        if Rows.Has('W-FAIL') or Rows.Has('E2-AFTER') then
            Error('R1: a failed test''s open row is there');
    end;
}
"#;

#[test]
fn under_a_disabled_runner_what_passed_or_was_committed_stays_for_the_later_tests_and_codeunits() {
    let o = results(DISABLED, TestIsolation::Disabled);
    let plain: Vec<_> = o.iter().map(|(c, t, x, _)| (*c, t.clone(), x.clone())).collect();
    for (_, t, x) in &plain {
        if t == "W2_InsertsFailRowThenFails" || t == "E2_CommitsThenFails" {
            assert!(fails_with(x, "fails on purpose"), "{t}: {o:?}");
        } else {
            assert_eq!(x, &Outcome::Pass, "{t}: {o:?}");
        }
    }
    let r1 = o.iter().find(|(_, t, _, _)| t == "R1_SeesWhatStayed").unwrap();
    assert!(r1.3.is_empty(), "{r1:?}");
}

// corpus:"LT SD Isol StartSession"/S1_RemovesTheSessionRow, corpus:"LT SD Isol StartSession"/S2_StartSessionInATest, corpus:"LT SD Isol StartSession"/S3_NextTestSeesTheSessionRow (S1-S3): under the Disabled runner (61304, and 61305 with no property)
// BC starts the session, it ends within the test's wait, `Session.IsSessionActive` then answers false, and its committed row
// is seen by the test and by the next one. Under Function the start raises BC's text (S2 under 61300).
const START_SESSION: &str = r#"
codeunit 50740 "Session Writer" { trigger OnRun() var R: Record "Row"; begin R.K := 'SESSION'; if R.Insert() then; end; }
codeunit 50741 "Starter"
{
    var Id: Integer;
    trigger OnRun() begin Session.StartSession(Id, Codeunit::"Session Writer"); end;
    procedure GetSessionId(): Integer begin exit(Id); end;
}
codeunit 50742 "Start Session"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure S2_StartSession()
    var Starter: Codeunit "Starter";
    begin
        if not Starter.Run() then Error('%1', GetLastErrorText());
        if Starter.GetSessionId() <= 0 then Error('session id %1', Starter.GetSessionId());
        if Session.IsSessionActive(Starter.GetSessionId()) then Error('still active');
        if not Rows.Has('SESSION') then Error('no row');
    end;
    [Test] procedure S3_NextTestSeesTheSessionRow() begin if not Rows.Has('SESSION') then Error('S3: no row'); end;
}
"#;

#[test]
fn start_session_fails_under_a_function_runner_and_runs_the_session_under_a_disabled_one() {
    let o = run(START_SESSION, TestIsolation::Function);
    assert_eq!(
        outcome(&o, "S2_StartSession"),
        &Outcome::Fail(
            "Sessions can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled.".into()
        )
    );
    let o = run(START_SESSION, TestIsolation::Disabled);
    assert_eq!(outcome(&o, "S2_StartSession"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "S3_NextTestSeesTheSessionRow"), &Outcome::Pass, "{o:?}");
}

// What no probe measures is refused: a start while the test holds an uncommitted write (whether the new session waits for
// it, and what it sees), an error in the new session, and a session started from a started session. The WorkDate a new
// session reads is its starter's (corpus-pr2924:"LT SHV Tests", StartedSession_VAR_RUN).
// A new session has its own SingleInstance codeunits and no manual subscriptions of the test (both are per session).
const START_SESSION_HELPERS: &str = r#"
codeunit 50740 "Session Writer" { trigger OnRun() var R: Record "Row"; begin R.K := 'SESSION'; if R.Insert() then; end; }
codeunit 50750 "Failing Writer" { trigger OnRun() begin Error('session fails'); end; }
codeunit 50751 "WorkDate Reader" { trigger OnRun() begin if WorkDate() <> DMY2Date(15, 1, 2020) then Error('other WorkDate'); end; }
codeunit 50752 "Single" { SingleInstance = true; var N: Integer; procedure Bump(): Integer begin N += 1; exit(N); end; }
codeunit 50753 "Single Writer"
{
    trigger OnRun() var S: Codeunit "Single"; R: Record "Row"; begin R.K := Format(S.Bump()); R.Insert(); end;
}
codeunit 50755 "Nested Starter" { trigger OnRun() var Id: Integer; begin Session.StartSession(Id, Codeunit::"Session Writer"); end; }
"#;

/// One test codeunit `body` with the helpers, run on its own under the Disabled runner: the outcome of test `U`.
fn start_unpinned(body: &str) -> Outcome {
    let src = format!(
        "{START_SESSION_HELPERS}\ncodeunit 50754 \"Start Unpinned\"\n{{\n    Subtype = Test;\n    var Rows: Codeunit \"Rows\";\n    [Test] procedure U() {body}\n}}\n"
    );
    outcome(&run(&src, TestIsolation::Disabled), "U").clone()
}

#[test]
fn start_session_under_a_disabled_runner_refuses_what_no_probe_measures() {
    let o = start_unpinned(
        "var Id: Integer; begin Rows.Put('OPEN'); Session.StartSession(Id, Codeunit::\"Session Writer\"); end;",
    );
    assert!(not_run(&o, "uncommitted"), "{o:?}");
    let o = start_unpinned("var Id: Integer; begin Session.StartSession(Id, Codeunit::\"Failing Writer\"); end;");
    assert!(not_run(&o, "an error in the new session"), "{o:?}");
    let o = start_unpinned(
        "var Id: Integer; begin WorkDate(DMY2Date(15, 1, 2020)); Session.StartSession(Id, Codeunit::\"WorkDate Reader\"); end;",
    );
    assert_eq!(o, Outcome::Pass);
    // A session started from a started session's OnRun stays refused (al-runner issue 9504; al-vm bgsession.rs).
    let o = start_unpinned("var Id: Integer; begin Session.StartSession(Id, Codeunit::\"Nested Starter\"); end;");
    assert!(not_run(&o, "started from a background session or task"), "{o:?}");
    // A new session has SingleInstance codeunits of its own: they are per session.
    let o = start_unpinned(
        "var S: Codeunit \"Single\"; Id: Integer; begin S.Bump(); S.Bump(); Session.StartSession(Id, Codeunit::\"Single Writer\"); \
         if not Rows.Has('1') then Error('the session used the test session''s SingleInstance'); \
         if S.Bump() <> 3 then Error('the test session''s SingleInstance changed'); end;",
    );
    assert_eq!(o, Outcome::Pass);
}

// A session that fails keeps what it committed and loses its writes since its last Commit (corpus PR 2399,
// BgSessionRollback.al BR03 to BR06, corpus PR 2405 BgSessionBoundaries.al, corpus PR 2471
// BgSessionMatrix.al; assumption failed-session-rolls-back): served on BC 28 and 29 for the measured shapes (here two kinds of
// write and two Commits) and refused, as before, for what no cell measures (a NumberSequence call, SetTaskReady, an error raised by TestField,
// a Timeout).
const FAILED_SESSION: &str = r#"
codeunit 50756 "Failing Row Writer"
{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; begin R.K := 'SESSION-A'; R.Insert(); Commit(); R.K := 'SESSION-B'; R.Insert(); Error('session fails'); end;
}
codeunit 50757 "Two Kinds Writer"
{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; begin R.K := 'TWO-A'; R.Insert(); R.Modify(); Commit(); R.K := 'TWO-B'; R.Insert(); Commit(); R.K := 'TWO-C'; R.Insert(); R.Delete(); Error('session fails'); end;
}
codeunit 50759 "Number Sequence Writer"
{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; begin R.K := 'SESSION-A'; R.Insert(); if NumberSequence.Exists('NS') then; Error('session fails'); end;
}
codeunit 50760 "Test Field Writer"
{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; begin R.K := 'SESSION-A'; R.Insert(); R.TestField(K, 'OTHER'); end;
}
table 2000000175 "Scheduled Task"
{
    fields
    {
        field(1; ID; Guid) { }
        field(5; "Run Codeunit"; Integer) { }
        field(8; "Not Before"; DateTime) { }
        field(9; "Is Ready"; Boolean) { }
    }
    keys { key(PK; ID) { } }
}
codeunit 50761 "Set Task Ready Writer"
{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; ST: Record "Scheduled Task"; T: Guid; begin R.K := 'SESSION-A'; R.Insert(); T := TaskScheduler.CreateTask(Codeunit::"Failing Row Writer", 0, false); TaskScheduler.SetTaskReady(T); if ST.Count() < 0 then; Error('session fails'); end;
}
codeunit 50762 "Cancel Task Writer"
{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; ST: Record "Scheduled Task"; T: Guid; begin R.K := 'CANCEL-A'; R.Insert(); T := TaskScheduler.CreateTask(Codeunit::"Failing Row Writer", 0, false); TaskScheduler.CancelTask(T); if ST.Count() < 0 then; Error('session fails'); end;
}
codeunit 50758 "Failed Starter"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure Insert_CommitInsert_Error()
    var Id: Integer; R: Record "Row";
    begin
        R.K := 'START';
        Session.StartSession(Id, Codeunit::"Failing Row Writer", CompanyName(), R);
        if not Rows.Has('SESSION-A') then Error('the committed row is gone');
        if Rows.Has('SESSION-B') then Error('the open row stayed');
    end;
    [Test] procedure TwoKindsTwoCommits()
    var Id: Integer; R: Record "Row";
    begin
        R.K := 'START';
        Session.StartSession(Id, Codeunit::"Two Kinds Writer", CompanyName(), R);
        if not (Rows.Has('TWO-A') and Rows.Has('TWO-B')) then Error('a committed row is gone');
        if Rows.Has('TWO-C') then Error('the open row stayed');
    end;
    [Test] procedure NumberSequenceCall()
    var Id: Integer; R: Record "Row";
    begin
        R.K := 'START';
        Session.StartSession(Id, Codeunit::"Number Sequence Writer", CompanyName(), R);
    end;
    [Test] procedure SetTaskReadyCall()
    var Id: Integer; R: Record "Row";
    begin
        R.K := 'START';
        Session.StartSession(Id, Codeunit::"Set Task Ready Writer", CompanyName(), R);
    end;
    [Test] procedure CancelTaskCall()
    var Id: Integer; R: Record "Row"; ST: Record "Scheduled Task";
    begin
        R.K := 'START';
        Session.StartSession(Id, Codeunit::"Cancel Task Writer", CompanyName(), R);
        if ST.Count() <> 0 then Error('a task row stayed');
        if Rows.Has('CANCEL-A') then Error('the open row stayed');
    end;
    [Test] procedure TestFieldError()
    var Id: Integer; R: Record "Row";
    begin
        R.K := 'START';
        Session.StartSession(Id, Codeunit::"Test Field Writer", CompanyName(), R);
    end;
    [Test] procedure Timeout()
    var Id: Integer; R: Record "Row";
    begin
        R.K := 'START';
        Session.StartSession(Id, Codeunit::"Failing Row Writer", CompanyName(), R, 30000);
    end;
}
"#;

#[test]
fn a_failed_session_rolls_back_its_open_writes_on_bc_28_and_29() {
    for major in [28, 29] {
        let target = al_version::Target::for_bc(al_version::BcVersion::new(major, 5));
        let o = results_on(FAILED_SESSION, TestIsolation::Disabled, Some(&target));
        let t = |name: &str| o.iter().find(|(_, t, _, _)| t == name).unwrap();
        let served = t("Insert_CommitInsert_Error");
        assert_eq!(served.2, Outcome::Pass, "BC {major}: {o:?}");
        assert!(served.3.contains(&"failed-session-rolls-back"), "BC {major}: {o:?}");
        let two = t("TwoKindsTwoCommits");
        assert_eq!(two.2, Outcome::Pass, "BC {major}: {o:?}");
        // The session creates a task, cancels it and fails. BC 28.5 keeps no task and no row (standalone probe, run
        // local-20261224-161441-653353-28.5-standalone, cell CancelThenError; its control, which only creates the task and ends
        // without an error, keeps one).
        let cancel = t("CancelTaskCall");
        assert_eq!(cancel.2, Outcome::Pass, "BC {major}: {o:?}");
        assert!(cancel.3.contains(&"failed-session-rolls-back"), "BC {major}: {o:?}");
        for refused in ["NumberSequenceCall", "SetTaskReadyCall", "TestFieldError", "Timeout"] {
            assert!(
                not_run(&t(refused).2, "an error in the new session"),
                "BC {major} {refused}: {o:?}"
            );
        }
    }
    // BC 27 (corpus harness refuses StartSession in a test) inherits the nearest measured major, 28, and is flagged.
    let target = al_version::Target::for_bc(al_version::BcVersion::new(27, 5));
    let o = results_on(FAILED_SESSION, TestIsolation::Disabled, Some(&target));
    let served = o.iter().find(|(_, t, _, _)| t == "Insert_CommitInsert_Error").unwrap();
    assert_eq!(served.2, Outcome::Pass, "BC 27: {o:?}");
    assert!(served.3.contains(&"version-inherits-nearest-measured"), "BC 27: {o:?}");
    // No BC version: no measured major to take the cells from.
    let o = results_on(FAILED_SESSION, TestIsolation::Disabled, None);
    assert!(
        not_run(
            &o.iter()
                .find(|(_, t, _, _)| t == "Insert_CommitInsert_Error")
                .unwrap()
                .2,
            "an error in the new session"
        ),
        "{o:?}"
    );
}

// A Truncate or a Rename of a Record Link row in a failed session is not measured (the commit control of BC 28.5 shows no
// effect of the statement), so main's refusal is kept. One run per statement: a refused session taints every later reader
// of Record Link.
#[test]
fn a_failed_session_that_truncates_or_renames_record_links_is_not_served() {
    let by_record = r#"L.SetRange("Record ID", R.RecordId()); L.FindFirst();"#;
    let by_ref = r#"Ref.Open(Database::"Record Link"); Ref.Field(2).SetRange(R.RecordId()); Ref.FindFirst();"#;
    for (find, statement) in [
        (by_record, "L.Truncate();"),
        (by_record, r#"L.Rename(L."Link ID" + 1000000);"#),
        (by_ref, "Ref.Truncate();"),
        (by_ref, "Id := Ref.Field(1).Value; Ref.Rename(Id + 1000000);"),
    ] {
        let src = format!(
            r#"
table 2000000068 "Record Link"
{{
    fields
    {{
        field(1; "Link ID"; Integer) {{ AutoIncrement = true; }}
        field(2; "Record ID"; RecordId) {{ }}
        field(3; URL1; Text[2048]) {{ }}
        field(7; Description; Text[250]) {{ }}
        field(10; Created; DateTime) {{ }}
        field(11; "User ID"; Text[132]) {{ }}
        field(12; Company; Text[30]) {{ }}
    }}
    keys {{ key(PK; "Link ID") {{ Clustered = true; }} }}
}}
codeunit 50756 "Link Writer"
{{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; L: Record "Record Link"; Ref: RecordRef; Id: Integer;
    begin R.K := 'START'; {find} {statement} Error('session fails'); end;
}}
codeunit 50758 "Link Starter"
{{
    Subtype = Test;
    [Test] procedure Starts() var Id: Integer; R: Record "Row";
    begin R.K := 'START'; R.Insert(); R.AddLink('https://starter.example/', 'starter'); Commit();
        Session.StartSession(Id, Codeunit::"Link Writer", CompanyName(), R); end;
}}
"#
        );
        let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
        let o = results_on(&src, TestIsolation::Disabled, Some(&target));
        assert!(not_run(&o[0].2, "an error in the new session"), "{statement}: {o:?}");
    }
}

// corpus:"LT SD Isol Req Function" / the file header of corpus:"LT SD Isol Req Disabled" (Q1, Q2 and the readers): under a runner the
// codeunit's RequiredTestIsolation changes nothing.
#[test]
fn under_a_runner_required_test_isolation_has_no_effect() {
    let src = r#"
codeunit 50750 "Req Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure Q1_Inserts() begin Rows.Put('RD-1'); end;
    [Test] procedure Q2_Sees() begin if not Rows.Has('RD-1') then Error('Q2 under RequiredTestIsolation = Disabled: RD-1 gone'); end;
}
codeunit 50751 "Req Disabled Reader"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure N1_Sees() begin if not Rows.Has('RD-1') then Error('N1: RD-1 gone'); end;
}
"#;
    let o = run(src, TestIsolation::Function);
    assert!(fails_with(outcome(&o, "Q2_Sees"), "RD-1 gone"), "{o:?}");
    assert!(fails_with(outcome(&o, "N1_Sees"), "RD-1 gone"), "{o:?}");
    let o = run(src, TestIsolation::Disabled);
    assert_eq!(outcome(&o, "Q2_Sees"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "N1_Sees"), &Outcome::Pass, "{o:?}");
}

// corpus:"LT DJ Isol After Rollback" S2 and S3 under runner 61304 change isolated storage and a number sequence; what a
// later codeunit sees of them is not measured. A later codeunit whose reach cannot touch either runs (the probe's
// codeunits 61310-61318 run after 61309 on BC); one that reads isolated storage is not run.
#[test]
fn under_a_disabled_runner_only_a_later_codeunit_that_reaches_isolated_storage_depends_on_it() {
    let src = r#"
codeunit 50760 "Sets Storage"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure SetsIt() begin IsolatedStorage.Set('K', 'V', DataScope::Module); Rows.Put('SET'); end;
}
codeunit 50761 "Reads Rows"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure SeesTheRow() begin if not Rows.Has('SET') then Error('gone'); end;
}
codeunit 50762 "Reads Storage"
{
    Subtype = Test;
    [Test] procedure SeesTheKey() begin if not IsolatedStorage.Contains('K', DataScope::Module) then Error('gone'); end;
}
"#;
    let o = run(src, TestIsolation::Disabled);
    assert_eq!(outcome(&o, "SetsIt"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "SeesTheRow"), &Outcome::Pass, "{o:?}");
    assert!(not_run(outcome(&o, "SeesTheKey"), "isolated storage"), "{o:?}");
}

// The probe of the review of al-runner PR 8363 (shapes A to I). The failed test of A, B, D, E and F reaches no table, and
// the new sequence stays (corpus PR 1465, assumption sequence-after-failed-test: A as D1 SqCommitFail.al:758, B and D as
// C13 :541, E as D2 :800, F as D6 :1225). C inserts, writes a row and commits before it fails: the sequence stays (C4 :130).
// H inserts in an AutoRollback test, which the probe does not measure: main's result, the failed test takes it back
// (corpus:"LT DJ Isol After Rollback"/S3_NextOnNumberSequence S3 inserts, corpus:"LT DJ Isol After Rollback"/S4_CounterRowRolledBack S4 fails, corpus:"LT DJ Isol After Rollback"/S8_NumberSequenceStillExists S8 finds it gone, under runner 61301).
// I commits after its insert and fails without table access, which the probe does not measure: the next reader is refused.
// G: Next on a sequence that was there before the tests is kept (the file header of corpus:"LT Y56 D1 Deletes").
const SEQ_SHAPES: &str = r#"
table 50300 "Seq Row" { fields { field(1; "Entry No."; Integer) { } } keys { key(PK; "Entry No.") { Clustered = true; } } }
codeunit 50301 "Seq A"
{
    Subtype = Test;
    [Test] procedure A1_PassInsertsAndNext() begin NumberSequence.Insert('SEQA', 1, 1); if NumberSequence.Next('SEQA') <> 1 then Error('A1'); end;
    [Test] procedure A2_Fails() begin Error('A2 deliberate'); end;
    [Test] procedure A3_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQA')); end;
    [Test] procedure A4_ReadsNothing() begin Error('OBS ran'); end;
}
codeunit 50302 "Seq B"
{
    Subtype = Test;
    [Test] procedure B1_InsertsAndFails() begin NumberSequence.Insert('SEQB', 1, 1); NumberSequence.Next('SEQB'); Error('B1 deliberate'); end;
    [Test] procedure B2_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQB')); end;
}
codeunit 50303 "Seq C"
{
    Subtype = Test;
    [Test] procedure C1_InsertsCommitsFails() var R: Record "Seq Row"; begin NumberSequence.Insert('SEQC', 1, 1); R."Entry No." := NumberSequence.Next('SEQC'); R.Insert(); Commit(); Error('C1 deliberate'); end;
    [Test] procedure C2_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQC')); end;
    [Test] procedure C3_ReadsRowsOnly() var R: Record "Seq Row"; begin Error('OBS rows=%1', R.Count()); end;
    [Test] procedure C4_FailsPlain() begin Error('C4 deliberate'); end;
}
codeunit 50304 "Seq D"
{
    Subtype = Test;
    [Test] procedure D1_PassesEmpty() begin end;
    [Test] procedure D2_InsertsAndFails() begin NumberSequence.Insert('SEQD', 1, 1); NumberSequence.Next('SEQD'); Error('D2 deliberate'); end;
    [Test] procedure D3_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQD')); end;
}
codeunit 50305 "Seq E"
{
    Subtype = Test;
    [Test] procedure E1_CommitsARow() var R: Record "Seq Row"; begin R."Entry No." := 900; R.Insert(); Commit(); end;
    [Test] procedure E2_InsertsAndFails() begin NumberSequence.Insert('SEQE', 1, 1); NumberSequence.Next('SEQE'); Error('E2 deliberate'); end;
    [Test] procedure E3_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQE')); end;
}
codeunit 50306 "Seq F"
{
    Subtype = Test;
    [Test] procedure F1_InsertsCommits() begin NumberSequence.Insert('SEQF', 1, 1); NumberSequence.Next('SEQF'); Commit(); end;
    [Test] procedure F2_Fails() begin Error('F2 deliberate'); end;
    [Test] procedure F3_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQF')); end;
}
codeunit 50307 "Seq G"
{
    Subtype = Test;
    trigger OnRun() begin if not NumberSequence.Exists('SEQG') then NumberSequence.Insert('SEQG', 1, 1); end;
    [Test] procedure G1_NextCommitFails() begin NumberSequence.Next('SEQG'); Commit(); Error('G1 deliberate'); end;
    [Test] procedure G2_ReadsNext() begin Error('OBS next=%1', NumberSequence.Next('SEQG')); end;
}
codeunit 50308 "Seq H"
{
    Subtype = Test;
    [Test] [TransactionModel(TransactionModel::AutoRollback)] procedure H1_InsertsAutoRollback() begin NumberSequence.Insert('SEQH', 1, 1); NumberSequence.Next('SEQH'); end;
    [Test] procedure H2_Fails() begin Error('H2 deliberate'); end;
    [Test] procedure H3_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQH')); end;
}
codeunit 50309 "Seq I"
{
    Subtype = Test;
    [Test] procedure I1_InsertsCommitsFails() begin NumberSequence.Insert('SEQI', 1, 1); NumberSequence.Next('SEQI'); Commit(); Error('I1 deliberate'); end;
    [Test] procedure I2_PassesWithoutSequence() begin end;
    [Test] procedure I3_FailsAgain() begin Error('I3 deliberate'); end;
    [Test] procedure I4_ReadsExists() begin Error('OBS exists=%1', NumberSequence.Exists('SEQI')); end;
}
"#;

/// The shapes of `SEQ_SHAPES` under al-runner's own runner with TestIsolation = Codeunit. An AL runner codeunit (130450,
/// 61301) adds a platform commit before every test method (al_runner.rs, corpus:"LT RP Reader"/P4_TriggerWritesSurvive, corpus:"LT RP Reader"/P4_TriggerWritesWithCommitSurvive, corpus:"LT RP Reader"/P4_TriggerWritesSurviveAFailingTest, corpus:"LT RP Reader"/P4_MethodSeesRowOfOnBeforeTestRun P4): al-test-cli's
/// `isolation_probe` test runs the pinned shape under runner 61301.
fn seq_run() -> Vec<(u32, String, Outcome)> {
    run(SEQ_SHAPES, TestIsolation::Codeunit)
}

#[test]
fn a_failed_test_keeps_a_new_sequence_unless_an_autorollback_test_inserted_it() {
    let o = seq_run();
    for (test, seen) in [
        ("A3_ReadsExists", "OBS exists=Yes"),
        ("A4_ReadsNothing", "OBS ran"),
        ("B2_ReadsExists", "OBS exists=Yes"),
        ("D3_ReadsExists", "OBS exists=Yes"),
        ("H3_ReadsExists", "OBS exists=No"),
        ("C3_ReadsRowsOnly", "OBS rows=1"),
        ("C4_FailsPlain", "C4 deliberate"),
        ("G2_ReadsNext", "OBS next=2"),
    ] {
        assert_eq!(outcome(&o, test), &Outcome::Fail(seen.into()), "{test}: {o:?}");
    }
    assert_eq!(outcome(&o, "A1_PassInsertsAndNext"), &Outcome::Pass, "{o:?}");
}

#[test]
fn after_a_commit_in_a_test_body_a_measured_failure_keeps_the_new_sequence_and_an_unmeasured_one_is_refused() {
    let flagged = results(SEQ_SHAPES, TestIsolation::Codeunit);
    for test in [
        "A3_ReadsExists",
        "B2_ReadsExists",
        "C2_ReadsExists",
        "D3_ReadsExists",
        "E3_ReadsExists",
        "F3_ReadsExists",
    ] {
        let r = flagged.iter().find(|r| r.1 == test).unwrap();
        assert_eq!(
            (&r.2, r.3.as_slice()),
            (
                &Outcome::Fail("OBS exists=Yes".into()),
                ["sequence-after-failed-test"].as_slice()
            ),
            "{test}: {flagged:?}"
        );
    }
    let o = seq_run();
    assert!(not_run(outcome(&o, "I4_ReadsExists"), "'SEQI'"), "{o:?}");
    assert_eq!(outcome(&o, "I2_PassesWithoutSequence"), &Outcome::Pass, "{o:?}");
}

// Under a Disabled runner a codeunit that reaches isolated storage only in a handler function of its test, after an earlier
// codeunit changed it, is refused as one that reads it in the test body (the test just above); a later codeunit whose
// handler reaches no storage keeps its result.
#[test]
fn under_a_disabled_runner_a_storage_reader_in_a_handler_after_an_earlier_setter_is_refused() {
    let src = r#"
codeunit 50770 "Storage Setter"
{
    Subtype = Test;
    [Test] procedure SetsKey() begin IsolatedStorage.Set('K', 'left', DataScope::Module); end;
}
codeunit 50771 "Handler Storage Reader"
{
    Subtype = Test;
    var Seen: Text;
    [Test] [HandlerFunctions('Msg')] procedure ReadsKeyInHandler() begin Message('x'); Error('OBS key=%1', Seen); end;
    [MessageHandler] procedure Msg(T: Text[1024]) begin if not IsolatedStorage.Get('K', DataScope::Module, Seen) then Seen := 'none'; end;
}
codeunit 50772 "Handler Reads Nothing"
{
    Subtype = Test;
    [Test] [HandlerFunctions('Msg')] procedure ReadsNothingInHandler() begin Message('x'); Error('OBS ran'); end;
    [MessageHandler] procedure Msg(T: Text[1024]) begin end;
}
"#;
    let o = run(src, TestIsolation::Disabled);
    assert_eq!(outcome(&o, "SetsKey"), &Outcome::Pass, "{o:?}");
    assert!(
        not_run(
            outcome(&o, "ReadsKeyInHandler"),
            "Storage Setter, changed isolated storage or a number sequence"
        ),
        "{o:?}"
    );
    assert_eq!(
        outcome(&o, "ReadsNothingInHandler"),
        &Outcome::Fail("OBS ran".into()),
        "{o:?}"
    );
}

// Under a Disabled runner an earlier codeunit that only changed a number sequence (the shape of corpus
// SeqCompanyBoundaryFunction.al:4508 "SQFI Setup F P") refuses a later codeunit only for a NumberSequence call: one that
// calls only IsolatedStorage keeps its result. Runner bookkeeping of two separate stores (`al_vm::StorageKinds`).
#[test]
fn under_a_disabled_runner_a_sequence_only_carry_does_not_refuse_an_isolated_storage_only_codeunit() {
    let src = r#"
codeunit 50780 "Sequence Setter"
{
    Subtype = Test;
    [Test] procedure MakesSequence() begin if not NumberSequence.Exists('SQ780') then NumberSequence.Insert('SQ780'); Commit(); end;
}
codeunit 50781 "Storage Only Reader"
{
    Subtype = Test;
    [Test] procedure ReadsStorageOnly() begin IsolatedStorage.Set('K', 'v', DataScope::Module); Error('OBS storage ran'); end;
}
codeunit 50782 "Sequence Reader"
{
    Subtype = Test;
    [Test] procedure ReadsSequence() begin if NumberSequence.Exists('SQ780') then; Error('OBS sequence ran'); end;
}
"#;
    let o = run(src, TestIsolation::Disabled);
    assert_eq!(outcome(&o, "MakesSequence"), &Outcome::Pass, "{o:?}");
    assert_eq!(
        outcome(&o, "ReadsStorageOnly"),
        &Outcome::Fail("OBS storage ran".into()),
        "{o:?}"
    );
    assert!(
        not_run(
            outcome(&o, "ReadsSequence"),
            "Sequence Setter, changed isolated storage or a number sequence"
        ),
        "{o:?}"
    );
}

// The refusals a failed session keeps, each one step away from a served shape. The stopped transaction's error is
// measured from a guarded Codeunit.Run only (cells N01 to N03 and N05), also when an earlier one was trapped. A Media and
// a MediaSet import are measured as the session left them (BgSessionMedia.al, corpus PR 2734, cell PSNE here), so a set
// changed otherwise and a committed import stay refused.
const FAILED_SESSION_STOPS_AND_MEDIA: &str = r#"
table 50770 "Pics Row"
{
    fields { field(1; K; Code[20]) { } field(2; Pic; Media) { } field(3; Pics; MediaSet) { } }
    keys { key(PK; K) { } }
}
table 50771 "Bytes" { fields { field(1; K; Integer) { } field(2; Data; Blob) { } } keys { key(PK; K) { } } }
xmlport 50772 "Stop Port" { schema { textelement(root) { } } }
codeunit 50773 "Stop Inner" { trigger OnRun() begin end; }
codeunit 50774 "Stop Outer" { trigger OnRun() var R: Record "Row"; begin R.K := 'OUTER'; R.Insert(); if Codeunit.Run(Codeunit::"Stop Inner") then; end; }
codeunit 50775 "Import Stop Writer"
{
    TableNo = "Row";
    trigger OnRun() var R: Record "Row"; X: XmlPort "Stop Port"; Ok: Boolean;
    begin if Codeunit.Run(Codeunit::"Stop Outer") then; R.K := 'SESSION-A'; R.Insert(); Ok := X.Import(); end;
}
codeunit 50776 "Pics Source"
{
    procedure Open(var Tmp: Record "Bytes" temporary; var InS: InStream)
    var OutS: OutStream;
    begin Tmp.Data.CreateOutStream(OutS); OutS.WriteText('media'); Tmp.Insert(); Tmp.CalcFields(Data); Tmp.Data.CreateInStream(InS); end;
}
codeunit 50777 "Set Removed Writer"
{
    TableNo = "Row";
    trigger OnRun() var P: Record "Pics Row"; Tmp: Record "Bytes" temporary; S: Codeunit "Pics Source"; InS: InStream;
    begin S.Open(Tmp, InS); P.K := 'P'; P.Pics.ImportStream(InS, 'x'); P.Pics.Remove(P.Pics.Item(1)); P.Insert(); Error('session fails'); end;
}
codeunit 50778 "Set Kept Writer"
{
    TableNo = "Row";
    trigger OnRun() var P: Record "Pics Row"; Tmp: Record "Bytes" temporary; S: Codeunit "Pics Source"; InS: InStream;
    begin S.Open(Tmp, InS); P.K := 'P'; P.Pics.ImportStream(InS, 'x'); P.Insert(); Error('session fails'); end;
}
codeunit 50779 "Committed Media Writer"
{
    TableNo = "Row";
    trigger OnRun() var P: Record "Pics Row"; Tmp: Record "Bytes" temporary; S: Codeunit "Pics Source"; InS: InStream;
    begin S.Open(Tmp, InS); P.K := 'P'; P.Pic.ImportStream(InS, 'x'); P.Insert(); Commit(); Error('session fails'); end;
}
codeunit 50780 "Failed Refusals"
{
    Subtype = Test;
    [Test] procedure ImportStopAfterTrappedStop()
    var Id: Integer; R: Record "Row"; begin R.K := 'START'; Session.StartSession(Id, Codeunit::"Import Stop Writer", CompanyName(), R); end;
    [Test] procedure MediaSetImportRemoved()
    var Id: Integer; R: Record "Row"; begin R.K := 'START'; Session.StartSession(Id, Codeunit::"Set Removed Writer", CompanyName(), R); end;
    [Test] procedure MediaSetImport()
    var Id: Integer; R: Record "Row"; begin R.K := 'START'; Session.StartSession(Id, Codeunit::"Set Kept Writer", CompanyName(), R); end;
    [Test] procedure CommittedMediaImport()
    var Id: Integer; R: Record "Row"; begin R.K := 'START'; Session.StartSession(Id, Codeunit::"Committed Media Writer", CompanyName(), R); end;
}
"#;

#[test]
fn a_failed_session_serves_a_set_import_and_refuses_an_unmeasured_stop_changed_set_or_committed_media() {
    let target = al_version::Target::for_bc(al_version::BcVersion::new(29, 0));
    let o = results_on(FAILED_SESSION_STOPS_AND_MEDIA, TestIsolation::Disabled, Some(&target));
    for name in [
        "ImportStopAfterTrappedStop",
        "MediaSetImportRemoved",
        "CommittedMediaImport",
    ] {
        let t = o.iter().find(|(_, t, _, _)| t == name).unwrap();
        assert!(not_run(&t.2, "an error in the new session"), "{name}: {o:?}");
    }
    let set = o.iter().find(|(_, t, _, _)| t == "MediaSetImport").unwrap();
    assert_eq!(set.2, Outcome::Pass, "{o:?}");
    assert!(set.3.contains(&"failed-session-rolls-back"), "{o:?}");
}
