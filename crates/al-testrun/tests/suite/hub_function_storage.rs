//! BC's TestRunnerHub with RequiredTestIsolation = Function: what the end of a test leaves of an isolated storage key that
//! was there before the codeunit (al-vm `storage_checkpoint/hub_rollback.rs`, assumption `hub-function-storage`, cells K4
//! and K5 of corpus PR 1749, al-runner issue 9815). The neighbors of every flipped fact are in
//! tests/neighbors/9815-hub-function-storage.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

/// The reporter's repro of al-runner issue 9815, unchanged.
const REPRO: &str = r#"
codeunit 50100 "Hub Key Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        IsolatedStorage.Set('HUBKEY1', 'v0', DataScope::Module);
        IsolatedStorage.Set('HUBKEY2', 'v0', DataScope::Company);
    end;
}

codeunit 50101 "Hub Key Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('HUBKEY1', DataScope::Module) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.SetEncrypted('HUBKEY1', 'v1', DataScope::Module);
        IsolatedStorage.Set('HUBKEY2', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_ReadsModuleKey()
    var
        Value: Text;
    begin
        IsolatedStorage.Get('HUBKEY1', DataScope::Module, Value);
        if Value <> 'v0' then
            Error('Module key: expected v0, got %1', Value);
    end;

    [Test]
    procedure C_ReadsCompanyKey()
    var
        Value: Text;
    begin
        IsolatedStorage.Get('HUBKEY2', DataScope::Company, Value);
        if Value <> 'v0' then
            Error('Company key: expected v0, got %1', Value);
    end;
}
"#;

/// Each test's outcome and assumption ids, run through the hub (`--isolation required`) on BC `bc`.
fn run(src: &str, bc: &str) -> Vec<(String, Outcome, Vec<&'static str>)> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    let opts = RunOptions {
        required_isolation: true,
        strict_order: true,
        ..Default::default()
    };
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        Some(&target),
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    let mut out: Vec<_> = rt
        .results()
        .iter()
        .map(|r| {
            let ids = r.assumptions.iter().map(|a| a.info().id).collect();
            (r.test.clone(), r.outcome.clone(), ids)
        })
        .collect();
    out.sort_by(|a, b| a.0.cmp(&b.0));
    out
}

fn of<'a>(o: &'a [(String, Outcome, Vec<&'static str>)], test: &str) -> (&'a Outcome, &'a [&'static str]) {
    let r = o
        .iter()
        .find(|r| r.0 == test)
        .unwrap_or_else(|| panic!("no {test} in {o:?}"));
    (&r.1, &r.2)
}

// K4 (Module, SetEncrypted) and K5 (Company, Set) of corpus PR 1749 on BC 29: the next test reads v0 through the
// assumption. The repro's third test reads the Company key as the next test's rollback left it (v0, the reporter's
// expected result in issue 9815), through the same assumption: main ran it (Fail, "got v1"), so it is not refused.
#[test]
fn issue_9815_the_later_tests_read_the_key_as_it_was_through_the_assumption() {
    let o = run(REPRO, "29.0");
    assert_eq!(of(&o, "A_Changes").0, &Outcome::Pass, "{o:?}");
    for test in ["B_ReadsModuleKey", "C_ReadsCompanyKey"] {
        let (r, ids) = of(&o, test);
        assert_eq!(r, &Outcome::Pass, "{test}: {o:?}");
        assert!(ids.contains(&"hub-function-storage"), "{test}: {o:?}");
    }
}

// BC 28: not measured, main's result (the key as test a left it, no refusal).
#[test]
fn issue_9815_on_bc_28_the_key_stays_as_the_test_left_it() {
    let o = run(REPRO, "28.0");
    assert_eq!(
        of(&o, "B_ReadsModuleKey").0,
        &Outcome::Fail("Module key: expected v0, got v1".into()),
        "{o:?}"
    );
    assert_eq!(
        of(&o, "C_ReadsCompanyKey").0,
        &Outcome::Fail("Company key: expected v0, got v1".into()),
        "{o:?}"
    );
}
