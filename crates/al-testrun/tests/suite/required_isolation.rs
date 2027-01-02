//! `RunOptions::required_isolation`: each test codeunit runs under its own `RequiredTestIsolation`, as BC's TestRunnerHub
//! runs a test codeunit without handlers (the corpus CI on BC 28 and later). Pinned by
//! the file header of corpus:"LT QU Codeunit A" (lines 10-16 and 25-39).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const ROWS: &str = r#"
table 50600 "Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50601 "Rows"
{
    procedure Put(K: Text) var R: Record "Row"; begin R.K := CopyStr(K, 1, 20); R.Insert(); end;
    procedure Count(): Integer var R: Record "Row"; begin exit(R.Count()); end;
}
"#;

fn run(src: &str, required: bool) -> Vec<(u32, String, Outcome)> {
    // ADR-066 amendment 12: these tests pin what BC's order carries (`--strict-order`).
    run_with(
        src,
        RunOptions {
            required_isolation: required,
            strict_order: true,
            ..Default::default()
        },
    )
}

/// `al-test-cli`'s route: the corpus CI script chooses the hub (`RunOptions::hub_by_ci_script`).
fn run_ci_script(src: &str) -> Vec<(u32, String, Outcome)> {
    run_with(
        src,
        RunOptions {
            required_isolation: true,
            hub_by_ci_script: true,
            strict_order: true,
            ..Default::default()
        },
    )
}

fn run_with(src: &str, opts: RunOptions) -> Vec<(u32, String, Outcome)> {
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
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    let mut out: Vec<_> = rt
        .results()
        .iter()
        .map(|r| (r.codeunit, r.test.clone(), r.outcome.clone()))
        .collect();
    out.sort_by(|a, b| (a.0, &a.1).cmp(&(b.0, &b.1)));
    out
}

fn assumptions_of(src: &str, required: bool, test: &str) -> Vec<al_builtins::assumptions::Assumption> {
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
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            required_isolation: required,
            strict_order: true,
            ..Default::default()
        },
    );
    let r = rt.results().iter().find(|r| r.test == test);
    r.unwrap_or_else(|| panic!("no {test}")).assumptions.clone()
}

fn outcome<'a>(o: &'a [(u32, String, Outcome)], test: &str) -> &'a Outcome {
    &o.iter()
        .find(|(_, t, _)| t == test)
        .unwrap_or_else(|| panic!("no {test} in {o:?}"))
        .2
}

// corpus:"LT QU Function A"/QU_F05_WriteTxAroundCommit, corpus:"LT QU Function A"/QU_F06_CodeunitRunAfterCommit (QU_F04_NextTestSees) and corpus:"LT QU Function A"/QU_F09_LaterTestSeesCommittedRows (QU_F09): under RequiredTestIsolation = Function the
// next test sees nothing, the rows a Commit() wrote included.
const FUNCTION: &str = r#"
codeunit 50610 "F"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    var Rows: Codeunit "Rows";
    [Test] procedure F1_Commits() begin Rows.Put('F1'); Commit(); end;
    [Test] procedure F2_NoCommit() begin Rows.Put('F2'); end;
    [Test] procedure F3_SeesNothing() begin if Rows.Count() <> 0 then Error('rows: %1', Rows.Count()); end;
}
"#;

#[test]
fn function_isolation_from_the_property_rolls_back_a_commit_inside_a_test() {
    let o = run(FUNCTION, true);
    for t in ["F1_Commits", "F2_NoCommit", "F3_SeesNothing"] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
    }
}

// QuCommitIsolation.al:10-16 and 36-39: under Microsoft's runner 130450 (the BC 27 legs) the property has no effect: the
// codeunit runs under Codeunit isolation and the next test sees the rows.
#[test]
fn without_the_hub_the_property_has_no_effect() {
    let o = run(FUNCTION, false);
    assert_eq!(outcome(&o, "F1_Commits"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "F3_SeesNothing"), &Outcome::Fail("rows: 2".into()), "{o:?}");
}

// QuCommitIsolation.al:572-718 (QU_D04, QU_D09, QU_D11): under RequiredTestIsolation = Disabled the rows persist into
// the next codeunit, the write still open when a test ended included. A codeunit that runs before them does not see them;
// a later codeunit that reads the table does (codeunits run in ascending id order, the file header of corpus:"LT QU Codeunit A").
const DISABLED: &str = r#"
codeunit 50620 "Before"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure B0_SeesNone() begin if Rows.Count() <> 0 then Error('before: %1', Rows.Count()); end;
}
codeunit 50621 "DA"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure D1_NoCommit() begin Rows.Put('D1'); end;
    [Test] procedure D2_CommitThenWrite() begin Rows.Put('D2'); Commit(); Rows.Put('D3'); end;
    [Test] procedure D3_SeesThree() begin if Rows.Count() <> 3 then Error('in DA: %1', Rows.Count()); end;
}
codeunit 50622 "DB"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure D4_NextCodeunitSeesThree() begin if Rows.Count() <> 3 then Error('in DB: %1', Rows.Count()); end;
}
codeunit 50623 "After"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure A1_LaterCodeunitSeesThree() begin if Rows.Count() <> 3 then Error('after: %1', Rows.Count()); end;
}
codeunit 50624 "Unrelated"
{
    Subtype = Test;
    [Test] procedure U1_ReadsNothingOfIt() begin end;
}
"#;

// `B0` runs under runner 130450 (no TestPermissions = Disabled) and comes before DA and DB in id order. Whether BC runs the
// 130450 leg before or after the hub leg is not measured by a corpus case (the file header of corpus:"LT RQ Codeunit A" states it in the header
// only), so a 130450 codeunit placed before a hub codeunit that can leave rows, and that reads them, is not run.
#[test]
fn disabled_isolation_from_the_property_keeps_everything_for_the_later_codeunits() {
    let o = run(DISABLED, true);
    assert!(
        not_run(outcome(&o, "B0_SeesNone"), "\"DA\", a codeunit on the TestRunnerHub"),
        "{o:?}"
    );
    for t in [
        "D1_NoCommit",
        "D2_CommitThenWrite",
        "D3_SeesThree",
        "D4_NextCodeunitSeesThree",
        "A1_LaterCodeunitSeesThree",
        "U1_ReadsNothingOfIt",
    ] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
    }
}

// The refusal of `B0` above needs a read of what the hub leg left: a 130450 codeunit before DA that reads no table of it runs.
#[test]
fn a_codeunit_before_the_hub_writers_that_reads_nothing_of_them_runs() {
    let src = format!(
        "{DISABLED}\ncodeunit 50619 \"Early\" {{ Subtype = Test; [Test] procedure E0_ReadsNothing() begin end; }}"
    );
    let o = run(&src, true);
    assert_eq!(outcome(&o, "E0_ReadsNothing"), &Outcome::Pass, "{o:?}");
    assert!(
        not_run(outcome(&o, "B0_SeesNone"), "before or after it is not pinned"),
        "{o:?}"
    );
}

// A handler codeunit (`X`) reads only the table a runner 130450 codeunit's OnRun wrote (`A`, the file header of corpus:"LT QU Codeunit A":
// in id order under runner 130450). Only the hub writer's place against them is not pinned, and `X` reads nothing it
// wrote: it runs from what `A` left, as on main.
const HANDLER_AFTER_ONRUN: &str = r#"
table 50605 "Third" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50630 "Hub W"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure W1_Writes() begin Rows.Put('W'); end;
}
codeunit 50631 "OnRun A"
{
    Subtype = Test;
    trigger OnRun() var T: Record "Third"; begin T.K := 'A'; T.Insert(); end;
    [Test] procedure A1_Runs() begin end;
}
codeunit 50632 "Handler X"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('XMsg')]
    procedure X1_SeesOnRunRow() var T: Record "Third";
    begin Message('x'); if T.Count() <> 1 then Error('third: %1', T.Count()); end;
    [MessageHandler] procedure XMsg(M: Text[1024]) begin end;
}
"#;

#[test]
fn a_handler_codeunit_that_reads_only_an_onrun_writers_table_runs() {
    let o = run(HANDLER_AFTER_ONRUN, true);
    assert_eq!(outcome(&o, "X1_SeesOnRunRow"), &Outcome::Pass, "{o:?}");
}

// A 130450 codeunit (`Mid`) between two hub writers reads only the earlier writer's table: it runs and sees `W1`'s row, the
// same answer as main. Not pinned until corpus issue #1559 (runner issue 8917): with the 130450 leg first it would see
// none. A reader of `W2`'s tables is refused, naming `W2`.
const BETWEEN_HUB_WRITERS: &str = r#"
table 50606 "Other" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50640 "W1"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure W1_Writes() begin Rows.Put('W1'); end;
}
codeunit 50641 "Mid"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure M1_SeesW1() begin if Rows.Count() <> 1 then Error('mid: %1', Rows.Count()); end;
}
codeunit 50642 "Mid Other"
{
    Subtype = Test;
    [Test] procedure M2_ReadsOther() var T: Record "Other"; begin if T.Count() <> 0 then Error('other: %1', T.Count()); end;
}
codeunit 50643 "W2"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure W2_WritesOther() var T: Record "Other"; begin T.K := 'W2'; T.Insert(); end;
}
"#;

#[test]
fn a_codeunit_between_hub_writers_that_reads_only_the_earlier_ones_table_runs() {
    let o = run(BETWEEN_HUB_WRITERS, true);
    assert_eq!(outcome(&o, "M1_SeesW1"), &Outcome::Pass, "{o:?}");
    assert!(
        not_run(outcome(&o, "M2_ReadsOther"), "\"W2\", a codeunit on the TestRunnerHub"),
        "{o:?}"
    );
}

// The hub leg runs first, so a 130450 codeunit listed before a hub writer reads what the writer set. Measured 2026-12-26,
// standalone app on a local BC, the 28 series, minor 5, two equal runs, corpus CI route (TestRunnerHub leg first, then
// runner 130450; not BcContainerHelper; the writer also declared TestPermissions = Disabled there, which is what the CI
// script routes by): Contains is true.
#[test]
fn a_codeunit_before_a_hub_storage_writer_reads_what_the_hub_leg_set() {
    let o = run(
        r#"
codeunit 50650 "Early Storage"
{
    Subtype = Test;
    [Test] procedure S1_Reads() begin if IsolatedStorage.Contains('k', DataScope::Module) then Error('set'); end;
}
codeunit 50651 "Storage W"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure S2_Sets() begin IsolatedStorage.Set('k', 'v', DataScope::Module); end;
}
"#,
        true,
    );
    assert_eq!(outcome(&o, "S1_Reads"), &Outcome::Fail("set".into()), "{o:?}");
}

#[test]
fn without_the_hub_disabled_runs_as_codeunit_isolation() {
    let o = run(DISABLED, false);
    assert_eq!(outcome(&o, "D3_SeesThree"), &Outcome::Pass, "{o:?}");
    assert_eq!(
        outcome(&o, "D4_NextCodeunitSeesThree"),
        &Outcome::Fail("in DB: 0".into()),
        "{o:?}"
    );
}

fn not_run(o: &Outcome, part: &str) -> bool {
    matches!(o, Outcome::NotRun(w) if w.contains(part))
}

// What a Disabled codeunit leaves after a test that did not pass is not pinned (the file header of corpus:"LT QU Codeunit A": a test that fails
// after Commit() is not asked): a later codeunit that reads what it wrote is not run.
#[test]
fn a_reader_after_a_disabled_codeunit_with_a_failed_test_is_not_run() {
    let o = run(
        r#"
codeunit 50630 "DA"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure D1_Fails() begin Rows.Put('D1'); Commit(); Error('boom'); end;
}
codeunit 50631 "After"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure A1_Reads() begin if Rows.Count() <> 1 then Error('after: %1', Rows.Count()); end;
}
"#,
        true,
    );
    assert_eq!(outcome(&o, "D1_Fails"), &Outcome::Fail("boom".into()), "{o:?}");
    assert!(not_run(outcome(&o, "A1_Reads"), "Disabled"), "{o:?}");
}

// The hub runs only codeunits without handlers (the file header of corpus:"LT QU Codeunit A"); one with handlers runs under runner 130450 as
// Codeunit isolation (RqIsolationModes.al:673-839). RequiredTestIsolation = None is not pinned, and neither is whether a
// later codeunit with handlers sees what a Disabled codeunit left.
#[test]
fn what_the_hub_does_not_pin_is_refused() {
    let o = run(
        r#"
codeunit 50640 "FH"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    [Test] [HandlerFunctions('MH')] procedure H1() begin Message('x'); end;
    [MessageHandler] procedure MH(M: Text[1024]) begin end;
}
codeunit 50641 "FOnRun"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    trigger OnRun() begin end;
    [Test] procedure R1() begin end;
}
codeunit 50642 "NoneIso"
{
    Subtype = Test;
    RequiredTestIsolation = None;
    [Test] procedure N1() begin end;
}
codeunit 50643 "DA"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure D1() begin Rows.Put('D1'); end;
}
codeunit 50644 "HandlerReader"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] [HandlerFunctions('MH')] procedure HR1() begin Message('%1', Rows.Count()); end;
    [MessageHandler] procedure MH(M: Text[1024]) begin end;
}
"#,
        true,
    );
    // A codeunit with handlers runs under runner 130450, as Codeunit isolation (RqIsolationModes.al:673-839).
    assert_eq!(outcome(&o, "H1"), &Outcome::Pass, "{o:?}");
    // A codeunit with an OnRun trigger is pinned now (corpus:"LT RQ Function A").
    assert_eq!(outcome(&o, "R1"), &Outcome::Pass, "{o:?}");
    assert!(not_run(outcome(&o, "N1"), "None"), "{o:?}");
    assert_eq!(outcome(&o, "D1"), &Outcome::Pass, "{o:?}");
    assert!(
        not_run(
            outcome(&o, "HR1"),
            "\"DA\", a codeunit on the TestRunnerHub, wrote a table this test reads"
        ),
        "{o:?}"
    );
}

/// Codeunit A, whose OnRun and first test each write a row, and the next codeunit, which reads both; `header` stands in A.
fn on_run_and_test_rows(header: &str) -> String {
    r#"
codeunit 50645 "Route A"
{
    Subtype = Test;
    HEADER
    var Rows: Codeunit "Rows";
    trigger OnRun() begin Rows.Put('RUN'); end;
    [Test] procedure A1_Writes() begin Rows.Put('TAIL'); end;
    [Test] procedure A2_SeesTheTest() var R: Record "Row"; begin R.Get('TAIL'); end;
}
codeunit 50646 "Route B"
{
    Subtype = Test;
    [Test] procedure B1_OnRunRow() var R: Record "Row"; begin R.Get('RUN'); end;
    [Test] procedure B2_NoTestRow() var R: Record "Row"; begin if R.Get('TAIL') then Error('the row of the test is there'); end;
}
"#
    .replace("HEADER", header)
}

// The corpus CI script runs a codeunit on the hub only with TestPermissions = Disabled; any other runs under runner 130450,
// which gives it Codeunit isolation whatever its RequiredTestIsolation says (the file header of
// corpus:"LT RQ Codeunit A", lines 10-16). The rows: codeunits 89678 and 89679 of corpus PR 2655
// (testing/requiredtestisolation/CarryClock.al:15-16, :32-33).
#[test]
fn on_the_ci_script_route_the_required_isolation_needs_test_permissions_disabled() {
    for permissions in [
        "",
        "TestPermissions = NonRestrictive;",
        "TestPermissions = Restrictive;",
    ] {
        for isolation in ["Disabled", "Function"] {
            let header = format!("RequiredTestIsolation = {isolation}; {permissions}");
            let o = run_ci_script(&on_run_and_test_rows(&header));
            assert_eq!(o.len(), 4, "{header}: {o:?}");
            for (_, test, outcome) in &o {
                assert_eq!(outcome, &Outcome::Pass, "{header}: {test}: {o:?}");
            }
        }
    }
    // On the hub the row of the test stays under Disabled, and the next test does not see it under Function. The CI
    // script's route goes there with TestPermissions = Disabled, the property's route without it too.
    for (isolation, failing) in [("Disabled", "B2_NoTestRow"), ("Function", "A2_SeesTheTest")] {
        let disabled = format!("RequiredTestIsolation = {isolation}; TestPermissions = Disabled;");
        let o = run_ci_script(&on_run_and_test_rows(&disabled));
        assert!(matches!(outcome(&o, failing), Outcome::Fail(_)), "{o:?}");
        let o = run(
            &on_run_and_test_rows(&format!("RequiredTestIsolation = {isolation};")),
            true,
        );
        assert!(matches!(outcome(&o, failing), Outcome::Fail(_)), "{o:?}");
    }
}

// A Disabled codeunit that is not run left something on BC that is not known here: a later codeunit that names a table
// it names is not run. One that changed isolated storage makes every later codeunit not run, as who reads that is not
// followed.
#[test]
fn what_a_disabled_codeunit_that_did_not_run_or_changed_other_state_left_is_not_trusted() {
    let o = run(
        r#"
codeunit 50650 "DOnRun"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure D1() var R: Record "Row"; begin R.K := 'X'; R.Insert(); Debugger.Deactivate(); end;
}
codeunit 50651 "Reader"
{
    Subtype = Test;
    var Rows: Codeunit "Rows";
    [Test] procedure R1() begin if Rows.Count() <> 0 then Error('rows'); end;
}
codeunit 50652 "Unrelated"
{
    Subtype = Test;
    [Test] procedure U1() begin end;
}
"#,
        true,
    );
    assert!(not_run(outcome(&o, "D1"), "Debugger"), "{o:?}");
    assert!(not_run(outcome(&o, "R1"), "was"), "{o:?}");
    assert_eq!(outcome(&o, "U1"), &Outcome::Pass, "{o:?}");
    let o = run(
        r#"
codeunit 50660 "DStorage"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure S1() begin IsolatedStorage.Set('k', 'v', DataScope::Module); end;
}
codeunit 50661 "Later"
{
    Subtype = Test;
    [Test] procedure L1() begin end;
}
codeunit 50662 "Later Reader"
{
    Subtype = Test;
    [Test] procedure L2() begin if not IsolatedStorage.Contains('k', DataScope::Module) then Error('gone'); end;
}
"#,
        true,
    );
    assert_eq!(outcome(&o, "S1"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "L1"), &Outcome::Pass, "{o:?}");
    // The later reader finds the key. Measured 2026-12-26, standalone app on a local BC, the 28 series, minor 5, two equal
    // runs, corpus CI route (TestRunnerHub leg first, then runner 130450; not BcContainerHelper; DStorage also declared
    // TestPermissions = Disabled there).
    assert_eq!(outcome(&o, "L2"), &Outcome::Pass, "{o:?}");
}

// A Rename rewrites the rows of each table that relates to the renamed one, in the runtime and not in a trigger
// (corpus:"LT TR Arms"/Seed Rename_FollowsOnlyTheArmsThatApply). A Disabled codeunit whose Rename did not run here left
// rows on BC that the run does not have: a later reader of the related table is not run on the old ones. A reader of a
// table that no Rename rewrites and no reached code writes runs.
#[test]
fn a_reader_of_a_table_that_an_unfinished_rename_rewrites_is_not_run() {
    let o = run(
        r#"
table 50670 "RnA" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { } } }
table 50671 "RnB"
{
    fields { field(1; N; Integer) { } field(2; A; Code[10]) { TableRelation = "RnA"; } }
    keys { key(PK; N) { } }
}
table 50672 "RnC" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { } } }
codeunit 50670 "RnDisabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Rn1() var B: Record "RnB"; C: Record "RnC"; begin if not B.IsEmpty() or not C.IsEmpty() then Error('rows'); end;
    [Test] procedure Rn2() var A: Record "RnA"; begin A.FindFirst(); A.Rename('NEW'); end;
}
codeunit 50671 "RnReader"
{
    Subtype = Test;
    [Test] procedure RnB1() var B: Record "RnB"; begin if not B.IsEmpty() then Error('rows'); end;
}
codeunit 50672 "RnOther"
{
    Subtype = Test;
    [Test] procedure RnC1() var C: Record "RnC"; begin if not C.IsEmpty() then Error('rows'); end;
}
"#,
        true,
    );
    assert_eq!(outcome(&o, "Rn1"), &Outcome::Pass, "{o:?}");
    assert!(matches!(outcome(&o, "Rn2"), Outcome::Fail(_)), "{o:?}");
    assert!(not_run(outcome(&o, "RnB1"), "its test Rn2"), "{o:?}");
    assert_eq!(outcome(&o, "RnC1"), &Outcome::Pass, "{o:?}");
}

// StartSession in a test raises TestStartSessionNotAllowed under a runner's TestIsolation = Codeunit
// (corpus:"Test StartSession Record") and under RequiredTestIsolation = Function on the TestRunnerHub
// (RqIsolationModes.al:454-462). Under Disabled BC starts the session and it runs to its end (:585-614 RQ_D03, RQ_D04, BC 28
// and later): the session's codeunit runs inside the call.
const START_SESSION: &str = r#"
codeunit 50640 "Started" { trigger OnRun() begin end; }
codeunit 50641 "SF"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    [Test] procedure SF1() var Id: Integer; begin StartSession(Id, Codeunit::"Started"); end;
}
codeunit 50642 "SD"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure SD1() var Id: Integer; begin StartSession(Id, Codeunit::"Started"); end;
}
"#;

#[test]
fn start_session_under_the_hub_fails_under_function_and_runs_under_disabled() {
    let o = run(START_SESSION, true);
    assert_eq!(
        outcome(&o, "SF1"),
        &Outcome::Fail(
            "Sessions can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled.".into()
        ),
        "{o:?}"
    );
    assert_eq!(outcome(&o, "SD1"), &Outcome::Pass, "{o:?}");
}

// corpus:"LT RQ Function A" (RQ_F01-RQ_F04, hub, BC 28+): under RequiredTestIsolation = Function a codeunit with an OnRun
// trigger runs: OnRun runs once, its writes (committed and left open) survive into every test, a test's own write does not
// reach the next test, and StartSession fails with TestStartSessionNotAllowed (corpus:"LT RQ Function A"/RQ_F03_StartSession).
const FUNCTION_ONRUN: &str = r#"
codeunit 50630 "FO"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    var Rows: Codeunit "Rows"; Calls: Integer;
    trigger OnRun() begin Calls += 1; Rows.Put('ORCM'); Commit(); Rows.Put('ORNC'); end;
    [Test] procedure FO1_Writes() begin if Rows.Count() <> 2 then Error('t1 rows: %1', Rows.Count()); Rows.Put('T1'); end;
    [Test] procedure FO2_SeesOnRunOnly() begin if Rows.Count() <> 2 then Error('t2 rows: %1', Rows.Count()); if Calls <> 1 then Error('calls %1', Calls); end;
    [Test] procedure FO3_StartSession()
    var Id: Integer; R: Record "Row";
    begin
        asserterror Session.StartSession(Id, Codeunit::"Rows", CompanyName(), R);
        if GetLastErrorCode() <> 'TestStartSessionNotAllowed' then Error('code %1', GetLastErrorCode());
        if GetLastErrorText() <> 'Sessions can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled.' then Error('text %1', GetLastErrorText());
    end;
}
codeunit 50631 "FO Next"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    var Rows: Codeunit "Rows";
    [Test] procedure FO11_NextCodeunitSeesNothing() begin if Rows.Count() <> 0 then Error('next rows: %1', Rows.Count()); end;
}
"#;

#[test]
fn function_isolation_on_the_hub_keeps_what_onrun_wrote_for_each_test() {
    let o = run(FUNCTION_ONRUN, true);
    for t in [
        "FO1_Writes",
        "FO2_SeesOnRunOnly",
        "FO3_StartSession",
        "FO11_NextCodeunitSeesNothing",
    ] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
    }
}

// corpus:"LT RQ Disabled A"/RQ_D01_FirstTest, corpus:"LT RQ Disabled A"/RQ_D02_SecondTest, corpus:"LT RQ Disabled B"/RQ_D11_NextCodeunitSees (RQ_D01, RQ_D02, RQ_D11, hub, BC 28+): under RequiredTestIsolation = Disabled a
// codeunit with an OnRun trigger runs: the tests see OnRun's writes and each other's, and so does the next codeunit.
const DISABLED_ONRUN: &str = r#"
codeunit 50640 "DO"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    trigger OnRun() begin Rows.Put('ORCM'); Commit(); Rows.Put('ORNC'); end;
    [Test] procedure DO1_Writes() begin if Rows.Count() <> 2 then Error('t1 rows: %1', Rows.Count()); Rows.Put('T1'); end;
    [Test] procedure DO2_SeesAll() begin if Rows.Count() <> 3 then Error('t2 rows: %1', Rows.Count()); end;
}
codeunit 50641 "DO Next"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure DO11_NextCodeunitSeesAll() begin if Rows.Count() <> 3 then Error('next rows: %1', Rows.Count()); end;
}
"#;

#[test]
fn disabled_isolation_on_the_hub_keeps_what_onrun_wrote_for_the_later_codeunits() {
    let o = run(DISABLED_ONRUN, true);
    for t in ["DO1_Writes", "DO2_SeesAll", "DO11_NextCodeunitSeesAll"] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
    }
}

// corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees #else (RQ_C11 on BC 27): under Microsoft's runner 130450 a test codeunit's OnRun runs outside
// the codeunit isolation, so what it wrote, committed or not, reaches the later codeunits; the tests' writes do not.
const ONRUN_130450: &str = r#"
codeunit 50650 "CO"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Rows: Codeunit "Rows";
    trigger OnRun() begin Rows.Put('ORCM'); end;
    [Test] procedure CO1_SeesOnRun() begin if Rows.Count() <> 1 then Error('rows: %1', Rows.Count()); Rows.Put('T1'); end;
}
codeunit 50651 "CO Next"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure CO11_NextCodeunitReads() begin if Rows.Count() <> 1 then Error('next rows: %1', Rows.Count()); end;
    [Test] procedure CO12_ReadsNothing() begin end;
}
"#;

#[test]
fn under_runner_130450_what_onrun_wrote_reaches_the_later_codeunits() {
    let o = run(ONRUN_130450, false);
    for t in ["CO1_SeesOnRun", "CO11_NextCodeunitReads", "CO12_ReadsNothing"] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
    }
    // A codeunit on the TestRunnerHub (BC 28+, no handlers, TestPermissions = Disabled) rolls OnRun's writes back
    // (corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees).
    let o = run(ONRUN_130450, true);
    assert_eq!(
        outcome(&o, "CO11_NextCodeunitReads"),
        &Outcome::Fail("next rows: 0".into()),
        "{o:?}"
    );
}

// Under runner 130450 only what a test codeunit's OnRun writes reaches the later codeunits; its tests' writes are rolled
// back with the codeunit (corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees #else, RQ_C11 on BC 27). When OnRun does not run to its end here,
// a later codeunit that reads a table OnRun can write is not run; one that reads only a table the tests name runs. The
// codeunit's own tests run after the refused OnRun, flagged (ADR-083 decision 2).
const ONRUN_UNFINISHED_130450: &str = r#"
table 50602 "Other" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50670 "OnRun Unfinished"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun() var R: Record "Row"; begin R.K := 'OR'; R.Insert(); R.Consistent(false); end;
    [Test] procedure OU1() var X: Record "Other"; begin X.K := 'T'; X.Insert(); end;
}
codeunit 50671 "Reads Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure RR1() begin if Rows.Count() <> 1 then Error('rows: %1', Rows.Count()); end;
}
codeunit 50672 "Reads Other"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RO1() var X: Record "Other"; begin if not X.IsEmpty() then Error('other'); end;
}
"#;

#[test]
fn an_unfinished_onrun_under_runner_130450_blocks_only_readers_of_what_onrun_writes() {
    let o = run(ONRUN_UNFINISHED_130450, false);
    assert_eq!(outcome(&o, "OU1"), &Outcome::Pass, "{o:?}");
    assert!(
        assumptions_of(ONRUN_UNFINISHED_130450, false, "OU1")
            .contains(&al_builtins::assumptions::Assumption::RanAfterRefusedStep)
    );
    assert!(
        not_run(outcome(&o, "RR1"), "OnRun Unfinished, whose OnRun trigger"),
        "{o:?}"
    );
    assert_eq!(outcome(&o, "RO1"), &Outcome::Pass, "{o:?}");
}

// Under runner 130450 what a test codeunit's OnRun leaves in isolated storage and in the number sequences, committed and
// open, reaches the later codeunits as its rows do; the TestRunnerHub (BC 28+) drops it with the rows
// (corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunCommittedStorage, corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunSequences,
// corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunOpenWrites; corpus:"LT Y35 B6 Hub Reads"/C306_B6_OnRunStorage for the hub).
const ONRUN_STORAGE_130450: &str = r#"
codeunit 50680 "OnRun Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun()
    var V: BigInteger;
    begin
        IsolatedStorage.Set('C', 'committed', DataScope::Module);
        NumberSequence.Insert('S', 100, 1, false);
        V := NumberSequence.Next('S', false);
        Commit();
        IsolatedStorage.Set('O', 'open', DataScope::Module);
    end;
    [Test] procedure OS1() begin end;
}
codeunit 50681 "Reads Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RS1()
    var V: Text;
    begin
        if not IsolatedStorage.Get('C', DataScope::Module, V) then Error('no committed key');
        if not IsolatedStorage.Get('O', DataScope::Module, V) then Error('no open key');
        if not NumberSequence.Exists('S', false) then Error('no sequence');
        if NumberSequence.Next('S', false) <> 101 then Error('next');
    end;
}
"#;

#[test]
fn under_runner_130450_what_onrun_left_in_storage_and_sequences_reaches_the_later_codeunits() {
    let o = run(ONRUN_STORAGE_130450, false);
    assert_eq!(outcome(&o, "RS1"), &Outcome::Pass, "{o:?}");
    let o = run(ONRUN_STORAGE_130450, true);
    assert_eq!(outcome(&o, "RS1"), &Outcome::Fail("no committed key".into()), "{o:?}");
}

// An OnRun the lowering refuses (its reach is not known) that statically writes no table and no storage does not join the
// carry chain, as main's rule for tables has it (`onrun_writes`): a later codeunit that reads a table the refused
// codeunit's tests write still runs, the tests' own writes being rolled back with the codeunit. With `--no-deps` on BC 27
// every OnRun that reaches a Microsoft app is refused so.
const ONRUN_REFUSED_130450: &str = r#"
codeunit 50682 "OnRun Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun()
    var V: Variant; T: Text; L: Label 'abc', Locked = true; B: Boolean;
    begin
        V := B ? L : 5;
    end;
    [Test] procedure OR1() var Rows: Codeunit "Rows"; begin Rows.Put('own'); end;
}
codeunit 50683 "Reads Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RR1()
    var Rows: Codeunit "Rows";
    begin
        if Rows.Count() <> 0 then Error('rows');
    end;
}
"#;

#[test]
fn under_runner_130450_a_refused_onrun_that_writes_nothing_known_does_not_hold_back_a_later_codeunit() {
    // ADR-083 decision 2: the codeunit's own test runs after its refused OnRun, flagged.
    let o = run(ONRUN_REFUSED_130450, false);
    assert_eq!(outcome(&o, "OR1"), &Outcome::Pass, "{o:?}");
    assert!(
        assumptions_of(ONRUN_REFUSED_130450, false, "OR1")
            .contains(&al_builtins::assumptions::Assumption::RanAfterRefusedStep)
    );
    assert_eq!(outcome(&o, "RR1"), &Outcome::Pass, "{o:?}");
}

// Under runner 130450 a test's writes to isolated storage and its new number sequences are rolled back with the codeunit,
// but a number a test took from an older sequence (Next) is not given back: the later codeunits see it taken
// (testlibraries the file header of corpus:"LT Y35 A0 Prepare", C302_B2_TestWritesStorage corpus:"LT Y35 B2 Reads Test"/C302_B2_TestWritesStorage).
const TEST_NEXT_130450: &str = r#"
codeunit 50684 "Prepares Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun()
    var V: BigInteger;
    begin
        NumberSequence.Insert('S', 100, 1, false);
        V := NumberSequence.Next('S', false);
        IsolatedStorage.Set('D', 'old', DataScope::Module);
        Commit();
    end;
    [Test] procedure PS1() begin end;
}
codeunit 50685 "Test Takes Next"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure TN1()
    var V: BigInteger;
    begin
        V := NumberSequence.Next('S', false);
        NumberSequence.Insert('N', 1, 1, false);
        IsolatedStorage.Set('K', 'new', DataScope::Module);
        IsolatedStorage.Delete('D', DataScope::Module);
        Commit();
    end;
}
codeunit 50686 "Reads After Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RT1()
    var V: Text;
    begin
        if NumberSequence.Current('S', false) <> 101 then Error('current %1', NumberSequence.Current('S', false));
        if NumberSequence.Exists('N', false) then Error('new sequence');
        if IsolatedStorage.Contains('K', DataScope::Module) then Error('new key');
        if not IsolatedStorage.Get('D', DataScope::Module, V) then Error('deleted key');
    end;
}
"#;

#[test]
fn under_runner_130450_a_number_a_test_took_reaches_the_later_codeunits() {
    let o = run(TEST_NEXT_130450, false);
    assert_eq!(outcome(&o, "TN1"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "RT1"), &Outcome::Pass, "{o:?}");
    let restarted = TEST_NEXT_130450.replace(
        "V := NumberSequence.Next('S', false);\n        NumberSequence.Insert('N'",
        "NumberSequence.Restart('S', 5, false);\n        NumberSequence.Insert('N'",
    );
    // The Restart is rolled back with the codeunit (corpus:"LT Y56 R1 Restarts"/R1_Act, read by corpus:"LT Y56 R2 Reads"/R2_Act): the later
    // codeunit sees the number OnRun took, 100, not the 101 a Next in the test would have left.
    let o = run(&restarted, false);
    assert_eq!(outcome(&o, "RT1"), &Outcome::Fail("current 100".into()), "{o:?}");
}

// A codeunit that joins the carry chain only because its tests take numbers carries the state it started from: the install
// code already ran for it, and a later codeunit that starts from it must not run the install code again (an install that
// inserts a row would fail on the duplicate key).
const TEST_NEXT_AFTER_INSTALL: &str = r#"
codeunit 50691 "Install Row"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var Rows: Codeunit "Rows"; begin Rows.Put('INSTALL'); end;
}
codeunit 50687 "Makes Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun() var V: BigInteger; begin NumberSequence.Insert('S2', 1, 1, false); V := NumberSequence.Next('S2', false); end;
    [Test] procedure MX1() begin end;
}
codeunit 50688 "Takes Next"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure TX1() var V: BigInteger; begin V := NumberSequence.Next('S2', false); end;
}
codeunit 50689 "Reads Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RX1() var Rows: Codeunit "Rows"; begin if NumberSequence.Current('S2', false) <> 2 then Error('current'); if Rows.Count() <> 1 then Error('rows %1', Rows.Count()); end;
}
"#;

#[test]
fn a_codeunit_in_the_chain_for_its_tests_numbers_does_not_run_the_install_again() {
    let o = run(TEST_NEXT_AFTER_INSTALL, false);
    assert_eq!(outcome(&o, "RX1"), &Outcome::Pass, "{o:?}");
}

// Under runner 130450 a test that deletes an older sequence, or deletes it and inserts it again, has that rolled back with
// the codeunit: the later codeunits see the sequence as it was (corpus branch al-runtime-rs-staging-y56,
// codeunits/run-onrun/SeqCarry.al:100-104 D1_Act, read by D2_Act :164-165, SaaS BC 29). A test that took numbers from the
// sequence before it deleted it leaves what is not pinned: a later codeunit that can reach sequences is not run.
const TEST_DELETE_130450: &str = r#"
codeunit 50692 "Makes Sequences"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun()
    begin
        NumberSequence.Insert('D', 1, 1, false);
        NumberSequence.Insert('DI', 1, 1, false);
        Commit();
    end;
    [Test] procedure MS1() begin end;
}
codeunit 50693 "Deletes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure DL1()
    begin
        NumberSequence.Delete('D', false);
        NumberSequence.Delete('DI', false);
        NumberSequence.Insert('DI', 40, 1, false);
        if NumberSequence.Current('DI', false) <> 40 then Error('reinserted');
    end;
}
codeunit 50694 "Reads After Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RD1()
    begin
        if not NumberSequence.Exists('D', false) then Error('deleted');
        if NumberSequence.Current('D', false) <> 1 then Error('current d %1', NumberSequence.Current('D', false));
        if NumberSequence.Current('DI', false) <> 1 then Error('current di %1', NumberSequence.Current('DI', false));
        if NumberSequence.Next('DI', false) <> 1 then Error('next di');
    end;
}
"#;

#[test]
fn under_runner_130450_a_delete_a_test_made_is_rolled_back_for_the_later_codeunits() {
    let o = run(TEST_DELETE_130450, false);
    assert_eq!(outcome(&o, "DL1"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "RD1"), &Outcome::Pass, "{o:?}");
    // Pinned by corpus:"LT Y56 D1 Deletes"/D1_Act and corpus:"LT Y56 D2 Reads"/D2_Act (corpus pin 9cf26907): a clean pass, no assumption.
    assert_eq!(assumptions_of(TEST_DELETE_130450, false, "RD1"), vec![]);
    let took_first = TEST_DELETE_130450.replace(
        "NumberSequence.Delete('D', false);",
        "if NumberSequence.Next('D', false) <> 1 then Error('next');\n        NumberSequence.Delete('D', false);",
    );
    let o = run(&took_first, false);
    assert!(not_run(outcome(&o, "RD1"), "Deletes"), "{o:?}");
}

// Issue 6638, the reporter's repro: the install creates a sequence, an earlier codeunit restarts it, and a later codeunit
// inserts its own row and takes a number from the sequence. BC runs all three and passes them.
const ISSUE_6638: &str = r#"
codeunit 50621 "Repro Seq Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        if not NumberSequence.Exists('REPROSEQ') then
            NumberSequence.Insert('REPROSEQ', 1, 1);
    end;
}
codeunit 50630 "Repro Seq Restart Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RestartOfTheSequenceTheInstallCreatedKeepsIt()
    begin
        NumberSequence.Restart('REPROSEQ');
        if not NumberSequence.Exists('REPROSEQ') then Error('The sequence still exists after Restart');
    end;
}
codeunit 50631 "Repro Seq Later Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure ALaterCodeunitInsertsAndReadsItsOwnRow()
    var Rows: Codeunit "Rows";
    begin
        Rows.Put('First');
        if Rows.Count() <> 1 then Error('The row the test inserted is there');
    end;
    [Test] procedure ALaterCodeunitTakesANumberFromTheSequence()
    begin
        if NumberSequence.Next('REPROSEQ') < 1 then Error('The number taken is at least the start value');
    end;
}
"#;

#[test]
fn issue_6638_a_restart_in_an_earlier_codeunit_leaves_the_later_codeunits_runnable() {
    let o = run(ISSUE_6638, false);
    assert_eq!(
        outcome(&o, "RestartOfTheSequenceTheInstallCreatedKeepsIt"),
        &Outcome::Pass,
        "{o:?}"
    );
    assert_eq!(
        outcome(&o, "ALaterCodeunitInsertsAndReadsItsOwnRow"),
        &Outcome::Pass,
        "{o:?}"
    );
    assert_eq!(
        outcome(&o, "ALaterCodeunitTakesANumberFromTheSequence"),
        &Outcome::Pass,
        "{o:?}"
    );
    // The reporter's repro passes clean: corpus:"LT Y56 R1 Restarts"/R1_Act and corpus:"LT Y56 R2 Reads"/R2_Act pin the rollback (corpus pin 9cf26907).
    for t in [
        "RestartOfTheSequenceTheInstallCreatedKeepsIt",
        "ALaterCodeunitInsertsAndReadsItsOwnRow",
        "ALaterCodeunitTakesANumberFromTheSequence",
    ] {
        assert_eq!(assumptions_of(ISSUE_6638, false, t), vec![], "{t}");
    }
    // The Restart is rolled back: the later codeunit takes the install's first number, 1, not the 0 of a seedless Restart.
    let exact = ISSUE_6638.replace(
        "NumberSequence.Next('REPROSEQ') < 1",
        "NumberSequence.Next('REPROSEQ') <> 1",
    );
    let o = run(&exact, false);
    assert_eq!(
        outcome(&o, "ALaterCodeunitTakesANumberFromTheSequence"),
        &Outcome::Pass,
        "{o:?}"
    );
}

// Under runner 130450 a test's Restart of an older sequence is rolled back with the codeunit, and so are the numbers it
// took after the Restart; those it took before stay taken. A Restart in the OnRun trigger carries. Corpus branch
// al-runtime-rs-staging-y56, corpus:"LT Y56 R1 Restarts"/R1_Act, read by corpus:"LT Y56 R2 Reads"/R2_Act (SaaS BC 29:
// Y56-I-R Current 2, Y56-I-RS 1, Y56-O-R 1).
const TEST_RESTART_130450: &str = r#"
codeunit 50695 "Makes Restart Sequences"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun()
    var V: BigInteger;
    begin
        NumberSequence.Insert('R', 1, 1, false);
        NumberSequence.Insert('RS', 1, 1, false);
        NumberSequence.Insert('OR', 1, 1, false);
        NumberSequence.Restart('OR', 10, false);
        V := NumberSequence.Next('OR', false);
        Commit();
    end;
    [Test] procedure MR1() begin end;
}
codeunit 50696 "Restarts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    trigger OnRun() begin end;
    [Test] procedure RS1()
    var V: BigInteger;
    begin
        V := NumberSequence.Next('R', false);
        V := NumberSequence.Next('R', false);
        NumberSequence.Restart('R', 1, false);
        V := NumberSequence.Next('R', false);
        V := NumberSequence.Next('RS', false);
        NumberSequence.Restart('RS', 50, false);
        NumberSequence.Restart('OR', 30, false);
    end;
    [Test] procedure RS2()
    begin
        if NumberSequence.Current('R', false) <> 1 then Error('same codeunit r %1', NumberSequence.Current('R', false));
        if NumberSequence.Current('RS', false) <> 50 then Error('same codeunit rs');
    end;
}
codeunit 50697 "Reads After Restart"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure RR1()
    begin
        if NumberSequence.Current('R', false) <> 2 then Error('current r %1', NumberSequence.Current('R', false));
        if NumberSequence.Current('RS', false) <> 1 then Error('current rs %1', NumberSequence.Current('RS', false));
        if NumberSequence.Current('OR', false) <> 10 then Error('current or %1', NumberSequence.Current('OR', false));
        if NumberSequence.Next('R', false) <> 3 then Error('next r');
    end;
}
"#;

#[test]
fn under_runner_130450_a_restart_a_test_made_is_rolled_back_for_the_later_codeunits() {
    let o = run(TEST_RESTART_130450, false);
    assert_eq!(outcome(&o, "RS1"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "RS2"), &Outcome::Pass, "{o:?}");
    assert_eq!(outcome(&o, "RR1"), &Outcome::Pass, "{o:?}");
    let restarted_and_deleted = TEST_RESTART_130450.replace(
        "NumberSequence.Restart('OR', 30, false);",
        "NumberSequence.Restart('OR', 30, false);\n        NumberSequence.Delete('RS', false);",
    );
    let o = run(&restarted_and_deleted, false);
    assert!(not_run(outcome(&o, "RR1"), "Restarts"), "{o:?}");
}

/// Review round 1 of al-runner pull request 12131, HIGH 2: a session opens its company, and a subscriber reads what a failed
/// Disabled codeunit left (`store`: the row or the isolated storage value). Nobody knows that state, so the session opens as if it
/// had no subscriber: the test that starts it, and the ones after it, run as they do without the subscriber.
#[test]
fn a_started_session_whose_subscriber_reads_what_a_failed_codeunit_left_keeps_the_tests_running() {
    let stores = [
        ("A.K := 'A'; A.Insert();", "if A.Get('X') then"),
        (
            "IsolatedStorage.Set('K', 'V');",
            "if IsolatedStorage.Contains('X') then",
        ),
    ];
    for (writes, reads) in stores {
        let o = run(
            &format!(
                r#"
table 50690 "Arm" {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ Clustered = true; }} }} }}
codeunit 50691 "Open Subs"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Opened() var A: Record "Arm"; Rows: Codeunit "Rows"; begin {reads} Rows.Put('OPEN'); end;
}}
codeunit 50692 "Ses" {{ trigger OnRun() var Rows: Codeunit "Rows"; begin Rows.Put('SES'); end; }}
codeunit 50693 "D Fails"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure W1() var A: Record "Arm"; begin {writes} Commit(); Error('stop'); end;
}}
codeunit 50694 "D Starts"
{{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    var Rows: Codeunit "Rows";
    [Test] procedure S1() var Id: Integer; begin if not StartSession(Id, Codeunit::"Ses") then Error('no session'); if Rows.Count() <> 1 then Error('rows %1', Rows.Count()); end;
    [Test] procedure S2() begin if Rows.Count() <> 1 then Error('rows %1', Rows.Count()); end;
}}
"#
            ),
            true,
        );
        assert_eq!(outcome(&o, "S1"), &Outcome::Pass, "{reads}: {o:?}");
        assert_eq!(outcome(&o, "S2"), &Outcome::Pass, "{reads}: {o:?}");
    }
}

// A key that OnRun of a hub codeunit under Disabled isolation sets (Module or Company scope, absent before) or deletes
// (Module scope, present before) the next codeunit finds so, flagged (corpus-pr2941:"LT ISC Hub Reader"). The other shapes stay refused.
const ONRUN_KEYS_FOLLOWED: &str = r#"
codeunit 50700 "Keys Install" { Subtype = Install;
    trigger OnInstallAppPerCompany() begin
        IsolatedStorage.Set('GONE', 'before', DataScope::Module);
    end;
}
codeunit 50701 "Keys Helper"
{
    procedure Write()
    begin
        IsolatedStorage.Set('HELPED', 'onrun', DataScope::Module);
    end;
}
codeunit 50702 "Keys Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    trigger OnRun()
    var Helper: Codeunit "Keys Helper";
    begin
        IsolatedStorage.Set('NEW', 'onrun', DataScope::Module);
        Commit();
        IsolatedStorage.Set('COMP', 'onrun', DataScope::Company);
        IsolatedStorage.Delete('GONE', DataScope::Module);
        Helper.Write();
    end;
    [Test] procedure W1() begin end;
}
codeunit 50703 "Keys Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure R1_New() var V: Text; begin if not IsolatedStorage.Get('NEW', DataScope::Module, V) then Error('no'); if V <> 'onrun' then Error(V); end;
    [Test] procedure R2_Company() begin if not IsolatedStorage.Contains('COMP', DataScope::Company) then Error('no'); end;
    [Test] procedure R3_Gone() begin if IsolatedStorage.Contains('GONE', DataScope::Module) then Error('there'); end;
    [Test] procedure R4_Helped() begin if not IsolatedStorage.Contains('HELPED', DataScope::Module) then Error('no'); end;
}
"#;

// A codeunit on runner 130450 that stopped before it changed a store, and starts no session: the key that its rest can set
// keeps main's answer for a later reader, with no id.
#[test]
fn a_key_that_only_the_rest_of_an_unchanged_130450_codeunit_can_set_has_no_id() {
    let src = r#"
codeunit 50800 "Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    trigger OnRun() begin end;
    [Test] procedure T_Stops() begin GlobalLanguage(-5); IsolatedStorage.Set('RK', 'v', DataScope::Module); end;
}
codeunit 50801 "Reads"
{
    Subtype = Test;
    [Test] procedure T_Reads() begin if IsolatedStorage.Contains('RK', DataScope::Module) then Error('kept'); end;
}
"#;
    assert_eq!(outcome(&run(src, true), "T_Reads"), &Outcome::Pass);
    let id = al_builtins::assumptions::Assumption::DisabledTestIsolatedKeyNextCodeunit;
    assert!(!assumptions_of(src, true, "T_Reads").contains(&id));
}

#[test]
fn what_onrun_of_a_disabled_hub_codeunit_set_or_deleted_reaches_the_later_codeunits() {
    let o = run(ONRUN_KEYS_FOLLOWED, true);
    for t in ["R1_New", "R2_Company", "R3_Gone", "R4_Helped"] {
        assert_eq!(outcome(&o, t), &Outcome::Pass, "{t}: {o:?}");
        assert_eq!(
            assumptions_of(ONRUN_KEYS_FOLLOWED, true, t),
            [al_builtins::assumptions::Assumption::DisabledTestIsolatedKeyNextCodeunit],
            "{t}"
        );
    }
}

#[test]
fn an_onrun_change_of_another_shape_still_stops_the_later_readers() {
    for (body, scope) in [
        (
            "IsolatedStorage.Set('K', 'a', DataScope::Module); IsolatedStorage.Set('K', 'b', DataScope::Module);",
            "Module",
        ),
        ("IsolatedStorage.SetEncrypted('K', 'a', DataScope::Module);", "Module"),
        ("IsolatedStorage.Set('K', 'a', DataScope::User);", "User"),
        ("IsolatedStorage.Delete('CHELD', DataScope::Company);", "Company"),
        ("IsolatedStorage.Set('MHELD', 'b', DataScope::Module);", "Module"),
        ("IsolatedStorage.Set('CHELD', 'b', DataScope::Company);", "Company"),
    ] {
        let key = ["CHELD", "MHELD"].into_iter().find(|k| body.contains(k)).unwrap_or("K");
        let src = format!(
            r#"
codeunit 50709 "Install" {{ Subtype = Install;
    trigger OnInstallAppPerCompany() begin
        IsolatedStorage.Set('CHELD', 'a', DataScope::Company);
        IsolatedStorage.Set('MHELD', 'a', DataScope::Module);
    end;
}}
codeunit 50710 "Writer"
{{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;
    trigger OnRun() begin {body} end;
    [Test] procedure W1() begin end;
}}
codeunit 50711 "Reader"
{{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] procedure R1() begin if IsolatedStorage.Contains('{key}', DataScope::{scope}) then; end;
}}
"#
        );
        let o = run(&src, true);
        assert!(not_run(outcome(&o, "R1"), "changed isolated storage"), "{body}: {o:?}");
    }
}
