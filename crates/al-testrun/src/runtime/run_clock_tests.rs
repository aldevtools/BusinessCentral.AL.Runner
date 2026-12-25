//! The clock a test session reads: the run's clock, given to every codeunit of the run (ADR-045).
use super::*;
use al_sema::workspace::AppSource;

const TODAY: &str = "codeunit 60160 T
{
    Subtype = Test;

    [Test]
    procedure TodayIsTheDayTheOracleRan()
    begin
        if Format(Today, 0, 9) <> '2026-10-15' then Error('Today %1', Format(Today, 0, 9));
        if Format(DT2Date(CurrentDateTime), 0, 9) <> '2026-10-15' then Error('CurrentDateTime %1', Format(CurrentDateTime, 0, 9));
        if Format(WorkDate, 0, 9) <> '2026-10-15' then Error('WorkDate %1', Format(WorkDate, 0, 9));
    end;
}";

// The corpus oracle recorded values derived from Today on the day real BC ran (22:00 UTC on 2026-10-15); a run on
// another day gave "expected 10/15/26 but was 10/16/26". The run clock of a codeunit starts on the day of
// that codeunit's suite in the oracle.
#[test]
fn a_codeunit_run_with_a_clock_start_sees_that_day_as_today() {
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), TODAY.into())],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let engine = Engine::new(l.program.clone(), Vec::new().into_iter().collect());
    let oi = l.program.objects.iter().position(|o| o.id == Some(60160)).unwrap();
    // 2026-10-15T22:00:23Z
    let mut scratch = Scratch::new(crate::host::RunClock::At(1_792_101_623_000));
    let done = run_codeunit_core(
        &engine,
        &l,
        oi,
        None,
        TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        &mut scratch,
        None,
        false,
    );
    assert_eq!(done, vec![("TodayIsTheDayTheOracleRan".to_string(), Outcome::Pass)]);
}

// One run reads one clock (ADR-045, amendment of 2026-11-22): the install baseline and the test sessions over it. A
// caller that makes the baseline at the run's clock and then runs a codeunit over it must give that codeunit the same
// clock, not a fresh one begun when the codeunit runs.
#[test]
fn a_codeunit_run_over_a_baseline_reads_the_clock_the_baseline_was_made_on() {
    let dep = "table 60165 Stamped { fields { field(1; K; Code[10]) { } } }
        codeunit 60166 Inst { Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record Stamped; begin S.K := 'A'; S.Insert(); end; }";
    let main = "codeunit 60167 T { Subtype = Test;
        [Test] procedure TodayIsTheDayTheRowWasStamped() var S: Record Stamped;
        begin
            S.Get('A');
            if DT2Date(S.SystemCreatedAt) <> Today then
                Error('stamped %1, today %2', Format(DT2Date(S.SystemCreatedAt), 0, 9), Format(Today, 0, 9));
        end; }";
    let (ws, l) = al_sema::lower::compile_apps_with(
        vec![
            AppSource {
                id: "dep".into(),
                name: "dep".into(),
                dependencies: vec![],
                files: vec![("dep.al".into(), dep.into())],
            },
            AppSource {
                id: "main".into(),
                name: "main".into(),
                dependencies: vec!["dep".into()],
                files: vec![("main.al".into(), main.into())],
            },
        ],
        vec![al_sema::AppKind::Dependency, al_sema::AppKind::Workspace],
        &Default::default(),
        None,
        al_sema::check::Roots {
            baseline: true,
            ..Default::default()
        },
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let engine = Engine::new(l.program.clone(), Vec::new());
    // 2026-10-15T12:34:56.789Z: a day that is not the day the test runs.
    let clock = crate::host::RunClock::At(1_792_067_696_789);
    let base = crate::baseline::run(&engine, &l, None, clock).expect("the dependency app has install code");
    let oi = l.program.objects.iter().position(|o| o.name == "T").unwrap();
    let done = run_codeunit_full(
        &engine,
        &l,
        oi,
        Some(&base.baseline),
        TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        None,
        clock,
    );
    assert_eq!(done, vec![("TodayIsTheDayTheRowWasStamped".to_string(), Outcome::Pass)]);
}

// ADR-045 amendment 2026-12-23: a corpus codeunit starts at 12:34:56.789 of its oracle day, so a clock 12 hours before it
// (the install lead of issue 11009, not built yet) reads 00:34:56.789 of the same day, whatever second BC ran the suite.
// With the oracle's own second, a suite run before noon would have had its install code on the previous day.
#[test]
fn twelve_hours_before_a_codeunit_clock_is_the_same_day() {
    const DAY: i64 = 86_400_000;
    const HOUR: i64 = 3_600_000;
    // 2026-12-10T00:00:00Z, an ordinary oracle day, and 2027-01-01T00:00:00Z, the first day of a year.
    for day in [1_796_860_800_000_i64, 1_798_761_600_000] {
        for ran_at in [day, day + 300_000, day + DAY - 1] {
            let opts = RunOptions {
                clock_starts: Some(std::sync::Arc::new([(60167, ran_at)].into())),
                ..Default::default()
            };
            let crate::host::RunClock::At(start) = opts.codeunit_clock(60167, crate::host::RunClock::Wall) else {
                panic!("a codeunit with a clock start has a set clock");
            };
            // 00:34:56.789
            assert_eq!(start - 12 * HOUR, day + 34 * 60_000 + 56_789, "suite at {ran_at}");
        }
    }
}

// ADR-045 amendment 2026-12-24, point 4: install code runs on the day of the earliest codeunit start, before every start of that day whatever second
// BC ran the suites at, and a codeunit the oracle does not name starts on the day of the install code: a row in which install code stored
// `Today` holds that codeunit's `Today`, as it does in a run without an oracle.
#[test]
fn install_code_runs_on_the_earliest_start_and_a_codeunit_without_an_entry_starts_there() {
    const DAY: i64 = 86_400_000;
    const HOUR: i64 = 3_600_000;
    // 2026-12-10T00:00:00Z; the run itself began 14 days later.
    let day = 1_796_860_800_000_i64;
    let run = crate::host::RunClock::At(crate::host::run_clock_start(day + 14 * DAY));
    let first = crate::host::RunClock::At(crate::host::run_clock_start(day));
    let next = crate::host::RunClock::At(crate::host::run_clock_start(day + DAY));
    for (what, late, other, other_starts) in [
        ("both ran late on one day", day + 22 * HOUR, day + 23 * HOUR, first),
        ("one ran shortly after midnight", day + 22 * HOUR, day + 300_000, first),
        ("the run went over midnight", day + 22 * HOUR, day + DAY + 300_000, next),
    ] {
        let opts = RunOptions {
            clock_starts: Some(std::sync::Arc::new([(60167, late), (60168, other)].into())),
            ..Default::default()
        };
        let start = |clock: crate::host::RunClock| clock.start().expect("a set clock");
        assert_eq!(start(opts.install_clock(run)), start(first), "install code: {what}");
        assert_eq!(start(opts.codeunit_clock(60167, run)), start(first), "22:00: {what}");
        assert_eq!(
            start(opts.codeunit_clock(60168, run)),
            start(other_starts),
            "the other: {what}"
        );
        assert_eq!(start(opts.codeunit_clock(60169, run)), start(first), "no entry: {what}");
    }
    // Without an oracle all of them have the run's clock.
    let plain = RunOptions::default();
    assert_eq!(plain.install_clock(run).start(), run.start());
    assert_eq!(plain.codeunit_clock(60169, run).start(), run.start());
}
