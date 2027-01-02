//! A codeunit after a chain member that was not run (`carry_after.rs` `After::refused`): a test that reads a store the
//! member can change is not run, and every test whose stores it cannot change runs. The shape of corpus:"PA Misc Contracts"
//! after the probe LT SRB D9 (open probe, not pinned yet; al-runner issue 10496): the member takes numbers from a sequence
//! and deletes it, a later codeunit only reads it, and the codeunit after that has a sequence test among tests that call
//! none. The reader changes nothing, so that last codeunit runs whole.
//! Measured 2026-12-26, standalone app on a local BC, the 28 series, minor 5, two equal runs, runner 130450: every test of
//! codeunit 60230 passes.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const BASE: &str = r#"
codeunit 50221 SharedInstaller
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() begin NumberSequence.Insert('SHARED'); end;
}
"#;

const MAIN: &str = r#"
codeunit 60224 "Takes And Deletes"
{
    Subtype = Test;
    [Test] procedure TakesAndDeletes()
    begin
        if NumberSequence.Next('SHARED') <> 0 then Error('first');
        NumberSequence.Delete('SHARED');
    end;
}
codeunit 60228 "Reads Deleted"
{
    Subtype = Test;
    [Test] procedure ReadsShared()
    begin
        if NumberSequence.Exists('SHARED') then;
    end;
}
codeunit 60230 "Mixed"
{
    Subtype = Test;
    [Test] procedure A_NoCall() begin end;
    [Test] procedure B_OwnSequence()
    begin
        NumberSequence.Insert('OWN');
        if NumberSequence.Next('OWN') <> 0 then Error('own');
    end;
    [Test] procedure C_NoCall() begin end;
}
codeunit 60232 "No Calls"
{
    Subtype = Test;
    [Test] procedure D_NoCall() begin end;
}
"#;

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    }
}

#[test]
fn a_codeunit_after_a_refused_chain_member_runs_the_tests_it_cannot_affect() {
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app("main", &["base"], MAIN), app("base", &[], BASE)],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        &[
            super::chain_numbers::manifest("Me"),
            super::chain_numbers::manifest("Microsoft"),
        ],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            strict_order: true,
            ..Default::default()
        },
    )
    .expect("the run starts");
    let passed = |test: &str| {
        let r = rt
            .results()
            .iter()
            .find(|r| r.test == test)
            .unwrap_or_else(|| panic!("no result for {test}"));
        matches!(r.outcome, Outcome::Pass)
    };
    assert!(passed("A_NoCall"), "a test that calls no sequence runs");
    assert!(
        passed("B_OwnSequence"),
        "a test of its own sequence runs after a refused reader"
    );
    assert!(passed("C_NoCall"), "and so does the test after it");
    assert!(passed("D_NoCall"), "a codeunit with no sequence call runs");
}
