//! Al-runner issue 9941: the time limit stops a test at about its limit, also when the test spends its time in calls
//! and not in the iterations of a `while`, `repeat` or `for` loop: routines that call each other without a loop, a
//! native loop that runs a trigger per row (`ModifyAll` with triggers), and `foreach`. Each test here runs for minutes
//! without a limit; with a limit of one second each one is stopped and reported with the time-limit reason.

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};
use std::time::{Duration, Instant};

const SRC: &str = r#"
table 50941 "Limit Row"
{
    fields { field(1; "No."; Integer) { } field(2; Touched; Integer) { } }
    keys { key(PK; "No.") { } }
    trigger OnModify()
    var
        Spin: Codeunit "Limit Spin";
    begin
        Spin.Twice(22);
    end;
}
codeunit 50942 "Limit Spin"
{
    procedure Twice(N: Integer)
    begin
        if N = 0 then
            exit;
        Twice(N - 1);
        Twice(N - 1);
    end;
}
codeunit 50943 "Limit Reach"
{
    Subtype = Test;
    [Test]
    procedure A_CallsWithoutALoop()
    var
        Spin: Codeunit "Limit Spin";
    begin
        Spin.Twice(60);
    end;
    [Test]
    procedure B_NativeLoopOfTriggers()
    var
        R: Record "Limit Row";
        i: Integer;
    begin
        for i := 1 to 2000 do begin
            R."No." := i;
            R.Insert();
        end;
        R.ModifyAll(Touched, 1, true);
    end;
    [Test]
    procedure C_Foreach()
    var
        L: List of [Integer];
        a, b, c, d : Integer;
        i: Integer;
    begin
        L.Add(1);
        for i := 1 to 11 do
            L.AddRange(L);
        foreach a in L do
            foreach b in L do
                foreach c in L do
                    foreach d in L do;
    end;
    [Test]
    procedure D_Passes()
    begin
    end;
}
"#;

fn outcome(rt: &CorpusRuntime, name: &str) -> Outcome {
    rt.first_outcome(&CaseId {
        codeunit: 50943,
        name: name.into(),
    })
}

#[test]
fn the_time_limit_stops_calls_native_loops_and_foreach() {
    let started = Instant::now();
    // On a thread with the front end's stack, as `al-runner` runs it.
    let run = move || {
        CorpusRuntime::run_suites_with(
            vec![AppSource {
                id: "main".into(),
                name: "main".into(),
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
                test_time_limit: Some(Duration::from_secs(1)),
                ..RunOptions::default()
            },
        )
    };
    let rt = std::thread::Builder::new()
        .stack_size(al_testrun::RUNNER_STACK)
        .spawn(run)
        .unwrap()
        .join()
        .unwrap();
    let wall = started.elapsed();
    for t in ["A_CallsWithoutALoop", "B_NativeLoopOfTriggers", "C_Foreach"] {
        match outcome(&rt, t) {
            Outcome::NotRun(r) => assert!(
                r.starts_with("the test used more than the time limit of 1 s"),
                "{t}: {r}"
            ),
            o => panic!("{t}: {o:?}"),
        }
    }
    assert!(
        matches!(outcome(&rt, "D_Passes"), Outcome::Pass),
        "{:?}",
        outcome(&rt, "D_Passes")
    );
    // Three stopped tests of one second each, with room for a loaded machine; without the fix it takes hours.
    assert!(wall < Duration::from_secs(60), "{wall:?}");
}
