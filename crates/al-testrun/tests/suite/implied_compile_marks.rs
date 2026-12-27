//! A compile that used an implied dependency marks only the tests that reach its objects (al-runner issue 10087,
//! assumption `application-floor-implies-dependencies`, al-vm `app_graph.rs`): app `floor` sees `base` only through the
//! implied edge, extends its table and its enum and has a codeunit; the test app names both apps as declared dependencies.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun, TestResult};

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.to_string())],
    }
}

fn manifest(publisher: &str, implied: &[&str]) -> Manifest {
    Manifest {
        links: Default::default(),
        unsourced: Default::default(),
        implied_dependencies: implied.iter().map(|d| d.to_string()).collect(),
        propagate_dependencies: None,
        listed_dependencies: None,
        publisher: publisher.into(),
        version: "1.0.0.0".into(),
        resources: Vec::new(),
        include_source: false,
        target: String::new(),
        logo: None,
        description: None,
        layout_files: Vec::new(),
        id_ranges: Vec::new(),
        translations: false,
        package_data: false,
        package_data_files: Vec::new(),
        web_services: Default::default(),
        translation_files: Vec::new(),
        translation_source: None,
        runtime: None,
        app_json_keys: Vec::new(),
        internals_visible_to: Vec::new(),
        symbols: vec![],
    }
}

const BASE: &str = "table 50100 \"Base Row\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50101 \"Base Other\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50102 \"Base Cu\" { procedure Ping(): Integer begin exit(1); end; }
enum 50103 \"Base Kind\" { Extensible = true; value(0; None) { } }";

const FLOOR: &str =
    "tableextension 50110 \"Floor Row Ext\" extends \"Base Row\" { fields { field(50110; Extra; Integer) { } } }
codeunit 50111 \"Floor Cu\" { procedure Ping(): Integer begin exit(2); end; }
enumextension 50112 \"Floor Kind\" extends \"Base Kind\" { value(50112; FloorValue) { } }";

const TESTS: &str = "table 50120 \"Own Row\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50121 \"Floor Mark Tests\" { Subtype = Test;
    [Test] procedure OwnTableOnly() var R: Record \"Own Row\"; begin R.Id := 1; R.Insert(); end;
    [Test] procedure BaseCodeOnly() var C: Codeunit \"Base Cu\"; begin if C.Ping() <> 1 then Error('ping'); end;
    [Test] procedure BaseTableNotExtended() var R: Record \"Base Other\"; begin R.Id := 1; R.Insert(); end;
    [Test] procedure RunsFloorCode() var C: Codeunit \"Floor Cu\"; begin if C.Ping() <> 2 then Error('ping'); end;
    [Test] procedure TouchesExtendedTable() var R: Record \"Base Row\"; begin R.Id := 1; R.Insert(); end;
    [Test] procedure ReadsExtendedEnum() begin if Enum::\"Base Kind\".Names().Count() <> 2 then Error('names'); end;
}";

fn run(implied: &[&str]) -> CorpusRuntime {
    CorpusRuntime::try_run_suites_with(
        vec![
            app("tests", &["floor", "base"], TESTS),
            app("floor", &["base"], FLOOR),
            app("base", &[], BASE),
        ],
        vec![
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Dependency,
        ],
        &[manifest("Me", &[]), manifest("Me", implied), manifest("Microsoft", &[])],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("the run starts")
}

fn result<'a>(rt: &'a CorpusRuntime, test: &str) -> &'a TestResult {
    rt.results()
        .iter()
        .find(|r| r.test == test)
        .unwrap_or_else(|| panic!("{test} did not run"))
}

fn flagged(rt: &CorpusRuntime, test: &str) -> bool {
    let r = result(rt, test);
    assert_eq!(r.outcome, al_testrun::Outcome::Pass, "{test}");
    r.assumptions.contains(&Assumption::ApplicationFloorImpliesDependencies)
}

#[test]
fn only_tests_that_reach_the_floor_apps_unmeasured_objects_are_flagged() {
    let rt = run(&["base"]);
    // A table extension and a codeunit of such an app, and the table it extends, are what corpus PR 1843 measures
    // (`compiled_as_measured`): their compile carries no mark. Its enum extension and the enum it extends keep it.
    for clean in [
        "OwnTableOnly",
        "BaseCodeOnly",
        "BaseTableNotExtended",
        "RunsFloorCode",
        "TouchesExtendedTable",
    ] {
        assert!(!flagged(&rt, clean), "{clean}");
    }
    assert!(flagged(&rt, "ReadsExtendedEnum"));
}

#[test]
fn without_the_implied_edge_no_test_is_flagged() {
    let rt = run(&[]);
    for test in [
        "OwnTableOnly",
        "BaseCodeOnly",
        "BaseTableNotExtended",
        "RunsFloorCode",
        "TouchesExtendedTable",
        "ReadsExtendedEnum",
    ] {
        assert!(!flagged(&rt, test), "{test}");
    }
}
