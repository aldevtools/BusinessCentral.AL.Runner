//! A call that no test owns still refuses the whole codeunit after a chain member that changed isolated storage
//! (`carry_after.rs` `After::refused`, `PerTest::note_loose`, both calls in `run.rs`): the `ListTestCases` of a
//! data-driven procedure reads the key the carry left, and the test bodies call nothing. A neighbor app cannot hold this
//! shape: data-driven tests need BC 29 and runtime 18, and `tools/neighbor-diff.sh` runs every app on BC 27, 28 and 29.
//! Main refuses the codeunit whole in the same shape (corpus:"LT AC IsoStorage IsoLevel"/AC_IsoGet_DataScope_Text is the
//! pin of a Get of another key; the refusal of an unnamed read is main's answer, not measured).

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

#[test]
fn a_list_test_cases_read_of_the_carry_refuses_the_codeunit_whole_though_no_test_body_reads_it() {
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
        r.outcome.clone()
    };
    for t in ["F1_PlainNoCall", "F2_Rows"] {
        assert!(matches!(of(t), Outcome::NotRun(_)), "{t}: {:?}", of(t));
    }
}
