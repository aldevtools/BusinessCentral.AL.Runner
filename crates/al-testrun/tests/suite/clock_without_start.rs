//! The clock of a test codeunit the oracle has no start for (`RunOptions::clock_starts` holds no entry for it: a codeunit
//! without tests, or one the oracle did not record), in a run whose other codeunits start where real BC ran them. On BC's
//! TestRunnerHub every codeunit runs in one session in ascending id order and what a Disabled codeunit wrote is where the
//! next one starts (LgnDisabledLoginWrites.al:11, :22; QuCommitIsolation.al:572-718), so such a codeunit's writes must not
//! be stamped after the clock of the recorded codeunits that read them (LgnDisabledLoginWrites.al:479, :486: the User
//! Login row a Disabled codeunit's session left is not later than the end time of a later codeunit).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const SRC: &str = r#"
table 50630 "Stamp" { fields { field(1; K; Code[20]) { } field(2; At; DateTime) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50631 "Earliest"
{
    Subtype = Test;
    [Test] procedure E0_Runs() begin end;
}
codeunit 50632 "No Start"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure N1_Stamps() var S: Record "Stamp"; begin S.K := 'N'; S.At := CurrentDateTime(); S.Insert(); end;
}
codeunit 50633 "Recorded"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure R1_StampIsEarlier()
    var
        S: Record "Stamp";
    begin
        S.Get('N');
        if S.At >= CurrentDateTime() then
            Error('stamped %1, now %2', Format(S.At, 0, 9), Format(CurrentDateTime(), 0, 9));
        if DT2Date(S.At) <> Today() then
            Error('stamped on %1, today %2', Format(DT2Date(S.At), 0, 9), Format(Today(), 0, 9));
    end;
}
"#;

// 2026-10-15T19:39:02Z and one minute later: days before the day the test runs, as the oracle's times are.
const EARLIEST: i64 = 1_792_093_142_000;
const RECORDED: i64 = EARLIEST + 60_000;

#[test]
fn a_codeunit_without_a_start_stamps_no_later_than_the_recorded_codeunits_after_it() {
    let opts = RunOptions {
        required_isolation: true,
        strict_order: true,
        clock_starts: Some(std::sync::Arc::new(
            [(50631, EARLIEST), (50633, RECORDED)].into_iter().collect(),
        )),
        ..Default::default()
    };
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
        &opts,
    );
    let outcome = |test: &str| {
        let r = rt.results().iter().find(|r| r.test == test);
        r.unwrap_or_else(|| panic!("no {test}")).outcome.clone()
    };
    assert_eq!(outcome("N1_Stamps"), Outcome::Pass);
    assert_eq!(outcome("R1_StampIsEarlier"), Outcome::Pass);
}
