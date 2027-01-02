//! A write over a committed row that another variable changed since the read (al-vm `records/stale_rule.rs`): it raises
//! through BC's page runner, also right after a `TransactionModel::None` test whose write was refused. In a codeunit that runs
//! on the TestRunnerHub the runner writes, without the assumption's flag (al-runner issue 12942). No corpus case can show the
//! second half: BC raises some of those writes.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const SRC: &str = r#"
table 50900 "SR Row" { fields { field(1; PK; Code[10]) { } field(2; N; Integer) { } } keys { key(PK; PK) { Clustered = true; } } }
page 50901 "SR Actions"
{
    PageType = Card; SourceTable = "SR Row";
    actions { area(Processing) { action(Stale) { trigger OnAction() var H: Codeunit "SR Steps"; begin H.Stale(0); end; } } }
}
codeunit 50902 "SR Steps"
{
    procedure Seed() var R: Record "SR Row";
    begin
        if not R.Get('A') then begin R.PK := 'A'; R.Insert(); end;
        Commit();
    end;
    procedure Stale(Kind: Integer) var A: Record "SR Row"; B: Record "SR Row";
    begin
        B.Get('A'); A.Get('A'); A.N += 1; A.Modify(); B.N += 10;
        case Kind of 0: B.Modify(); 1: B.Delete(); 2: B.Rename('B'); end;
    end;
    procedure Swept() var A: Record "SR Row"; B: Record "SR Row";
    begin
        B.FindFirst(); A.ModifyAll(N, 5); B.N += 10; B.Modify();
    end;
}
codeunit 50903 "SR Tests"
{
    Subtype = Test; TestPermissions = Disabled; var H: Codeunit "SR Steps";
    [Test] procedure M() begin H.Seed(); end;
    // Seed commits, which ends the rollback a failed test leaves behind.
    [Test] procedure Modify() begin H.Seed(); H.Stale(0); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure Refused() var R: Record "SR Row"; begin R.PK := 'A'; asserterror R.Modify(); end;
    [Test] procedure AfterRefused() begin H.Seed(); H.Stale(0); end;
    [Test] procedure InAction() var P: TestPage "SR Actions"; begin H.Seed(); P.OpenView(); P.Stale.Invoke(); end;
    [Test] procedure Rename() begin H.Seed(); H.Stale(2); end;
    [Test] procedure Delete() begin H.Seed(); H.Stale(1); end;
}
codeunit 50904 "SR Sweep Tests"
{
    Subtype = Test; TestPermissions = Disabled; var H: Codeunit "SR Steps";
    // Its own codeunit and a Find: main's ModifyAll rule decides a buffer a Get read, and a failed test before it changes the
    // transaction state.
    [Test] procedure Sweep() begin H.Seed(); H.Swept(); end;
}
table 50905 "SR Master" { fields { field(1; "Code"; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 50906 "SR Child"
{
    fields { field(1; Id; Integer) { } field(2; Ref; Code[20]) { TableRelation = "SR Master" where(Name = const('N')); } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50907 "SR Rename Runner"
{
    var Same: Boolean;
    procedure SetSame() begin Same := true; end;
    trigger OnRun() var M: Record "SR Master"; Other: Record "SR Master";
    begin
        M.Get('X');
        if Same then M.Modify();
        Other.Get('X'); Other.Name := 'CHANGED'; Other.Modify();
        M.Rename('Y');
    end;
}
codeunit 50908 "SR Rename Tests"
{
    Subtype = Test; TestPermissions = Disabled; var Runner: Codeunit "SR Rename Runner";
    local procedure Seed() var M: Record "SR Master";
    begin
        M.DeleteAll(); M."Code" := 'X'; M.Name := 'N'; M.Insert(); Commit();
    end;
    [Test] procedure PinnedRename() begin
        Seed();
        if Runner.Run() then Error('renamed');
        if GetLastErrorCode() <> 'DB:RecordChanged' then Error('code %1', GetLastErrorCode());
    end;
    [Test] procedure RenameAfterSame() var M: Record "SR Master"; begin
        Seed(); Runner.SetSame();
        if not Runner.Run() then Error('not renamed: %1', GetLastErrorText());
        M.Get('Y');
    end;
}
"#;

/// The tests that write over the changed row.
const WRITES: [&str; 6] = ["Modify", "AfterRefused", "Sweep", "InAction", "Rename", "Delete"];

/// Each test of [`SRC`] with its outcome and whether it is flagged, on the TestRunnerHub (`hub`) or through the page runner.
fn run(hub: bool) -> Vec<(String, Outcome, bool)> {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), SRC.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            required_isolation: hub,
            hub_by_ci_script: hub,
            strict_order: true,
            ..Default::default()
        },
    );
    rt.results()
        .iter()
        .map(|r| {
            let flagged = r.assumptions.contains(&Assumption::StaleWriteAfterFreeRead);
            (r.test.clone(), r.outcome.clone(), flagged)
        })
        .collect()
}

fn of<'a>(results: &'a [(String, Outcome, bool)], test: &str) -> &'a (String, Outcome, bool) {
    results
        .iter()
        .find(|r| r.0 == test)
        .unwrap_or_else(|| panic!("no {test} in {results:?}"))
}

#[test]
fn through_the_page_runner_every_write_raises() {
    let results = run(false);
    for test in WRITES {
        let (_, outcome, _) = of(&results, test);
        assert!(matches!(outcome, Outcome::Fail(_)), "{test}: {outcome:?}");
    }
}

/// The stale Rename that corpus:"RBK Rename Blank Shapes"/StaleRecord_NonBlank pins raises without the assumption's flag. With a
/// Modify that changes nothing through the record before it, the assumption answers: the Rename is written.
#[test]
fn through_the_page_runner_the_pinned_rename_raises_without_a_flag() {
    let results = run(false);
    for (test, by_assumption) in [("PinnedRename", false), ("RenameAfterSame", true)] {
        let (_, outcome, flagged) = of(&results, test);
        assert!(matches!(outcome, Outcome::Pass), "{test}: {outcome:?}");
        assert_eq!(*flagged, by_assumption, "{test} flagged");
    }
}

#[test]
fn on_the_test_runner_hub_every_write_is_written_without_a_flag() {
    let results = run(true);
    for test in WRITES {
        let (_, outcome, flagged) = of(&results, test);
        // A stale Rename is not run on main either.
        let expected = match test {
            "Rename" => matches!(outcome, Outcome::NotRun(_)),
            _ => matches!(outcome, Outcome::Pass),
        };
        // Main's own ModifyAll rule decides no buffer a Find read, so Sweep is written too.
        assert!(expected, "{test}: {outcome:?}");
        assert!(!flagged, "{test} is flagged");
    }
}
