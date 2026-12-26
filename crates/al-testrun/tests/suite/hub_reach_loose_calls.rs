//! The `ListTestCases` of a data-driven procedure reads a key that a codeunit under RequiredTestIsolation = Disabled set:
//! a call that no test owns, the test bodies call nothing. The codeunit runs, and the cases that call listed carry the
//! assumption (`run.rs`, the `Step::Source` arm). A neighbor app cannot hold this shape: data-driven tests need the 29
//! series and runtime 18, and `tools/neighbor-diff.sh` runs every app on three majors.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const SRC: &str = r#"
interface ITestContext
{
}

interface ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text];
    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext;
}

codeunit 55400 "HRD B Sets Key"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure B_SetsKey()
    begin
        IsolatedStorage.Set('HRK', 'v', DataScope::Module);
        Commit();
    end;
}

codeunit 55406 "HRD F Case" implements ITestContext
{
}

codeunit 55407 "HRD F Source" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        V: Text;
        Cases: List of [Text];
    begin
        if IsolatedStorage.Get('HRK', DataScope::Module, V) then;
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "HRD F Case";
    begin
        exit(TestCase);
    end;
}

codeunit 55408 "HRD F Data Driven"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure F1_PlainNoCall()
    begin
    end;

    [TestDataSource(55407, 'Set')]
    procedure F2_Rows(Context: Interface ITestContext)
    begin
    end;
}
"#;

// Measured 2026-12-26, standalone app on a local BC 29.0, two equal runs, corpus CI route (TestRunnerHub leg first, then
// runner 130450; not BcContainerHelper): F1 and F2 pass, and the case name, which carried the value read there, was 'v'.
#[test]
fn a_list_test_cases_read_of_a_carried_key_runs_the_codeunit_and_flags_its_cases() {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").unwrap());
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
            files: vec![("main.al".into(), SRC.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        Some(&target),
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    let of = |name: &str| {
        let r = rt
            .results()
            .iter()
            .find(|r| r.test.starts_with(name))
            .unwrap_or_else(|| panic!("no {name}"));
        let ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        (r.outcome.clone(), ids)
    };
    assert_eq!(of("F1_PlainNoCall"), (Outcome::Pass, vec![]));
    assert_eq!(
        of("F2_Rows"),
        (Outcome::Pass, vec!["disabled-test-isolated-key-next-codeunit"])
    );
}
