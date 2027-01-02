//! An Extension Triggers install subscriber of the app under test written with the bare id 2000000010 runs as the one that
//! names the codeunit (assumption `subscriber-publisher-by-id`, corpus PR 1466, SbiSubscriberByIdTests.al:276). A test that
//! reads a table it inserts into or deletes from is a flagged pass (`install::assume_by_id_install_tables`). The same
//! subscriber in a dependency app is not measured: every test runs after it as a refused step (`dependency_platform_by_id`,
//! ADR-083 owner answer 4). The name form stays an
//! unflagged pass.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun, TestRunner};

/// The table "BI Inst Row" and the install subscriber that inserts its row, the publisher written as `publisher`.
fn installer(publisher: &str) -> String {
    format!(
        r#"
table 50230 "BI Inst Row"
{{
    fields {{ field(1; Id; Integer) {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
}}
codeunit 50231 "BI Inst Sub"
{{
    [EventSubscriber(ObjectType::Codeunit, {publisher}, 'OnInstallAppPerCompany', '', false, false)]
    local procedure OnInstall()
    var R: Record "BI Inst Row";
    begin
        R.Id := 7;
        R.Insert();
    end;
}}
"#
    )
}

const TEST: &str = r#"
codeunit 50932 "BI Inst Tests"
{
    Subtype = Test;
    [Test] procedure ReadsRow() var R: Record "BI Inst Row"; begin if not R.Get(7) then Error('no install row'); end;
}
"#;

/// App `id` with the dependencies `deps` and the source `src`.
pub(super) fn app(id: &str, deps: &[&str], src: String) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    }
}

/// The outcome of `ReadsRow` and whether it ran through `subscriber-publisher-by-id`; with `dependency` the table and the
/// subscriber are in a dependency app, else in the app under test.
fn run(publisher: &str, dependency: bool) -> (Outcome, bool) {
    let (apps, kinds) = if dependency {
        (
            vec![
                app("test", &["lib"], TEST.into()),
                app("lib", &[], installer(publisher)),
            ],
            vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        )
    } else {
        (
            vec![app("test", &[], format!("{}{TEST}", installer(publisher)))],
            vec![al_sema::AppKind::Workspace],
        )
    };
    run_apps(apps, kinds, "ReadsRow", Assumption::SubscriberPublisherById)
}

/// The outcome of test `test` of a run of `apps` (of the kinds `kinds`) and whether it ran through assumption `entry`.
pub(super) fn run_apps(
    apps: Vec<AppSource>,
    kinds: Vec<al_sema::AppKind>,
    test: &str,
    entry: Assumption,
) -> (Outcome, bool) {
    let r = result_of(apps, kinds, test);
    (r.outcome, r.assumptions.contains(&entry))
}

/// The result of test `test` of a run of `apps`.
pub(super) fn result_of(
    apps: Vec<AppSource>,
    kinds: Vec<al_sema::AppKind>,
    test: &str,
) -> al_testrun::runtime::TestResult {
    let manifests = vec![Manifest::default(); apps.len()];
    result_with(apps, kinds, &manifests, test)
}

/// [`result_of`] with the apps' manifests.
fn result_with(
    apps: Vec<AppSource>,
    kinds: Vec<al_sema::AppKind>,
    manifests: &[Manifest],
    test: &str,
) -> al_testrun::runtime::TestResult {
    result_in(apps, kinds, manifests, test, &RunOptions::default())
}

/// [`result_with`] under `options`.
fn result_in(
    apps: Vec<AppSource>,
    kinds: Vec<al_sema::AppKind>,
    manifests: &[Manifest],
    test: &str,
    options: &RunOptions,
) -> al_testrun::runtime::TestResult {
    let rt = CorpusRuntime::try_run_suites_with(
        apps,
        kinds,
        manifests,
        &Default::default(),
        // Data-driven tests need the 29 series.
        Some(&al_version::Target::for_bc(
            al_version::BcVersion::parse("29.0").unwrap(),
        )),
        Default::default(),
        &[SuiteRun::everything()],
        options,
    )
    .expect("runs");
    rt.results()
        .iter()
        .find(|t| t.test == test)
        .unwrap_or_else(|| {
            panic!(
                "no {test} in {:?}",
                rt.results().iter().map(|t| &t.test).collect::<Vec<_>>()
            )
        })
        .clone()
}

const NAME: &str = "Codeunit::\"Extension Triggers\"";

/// The same source with the subscriber's Skip flags `true, false`: a shape no pinned cell asserts (SbiFixtures.al:269-709 write
/// `false, false`), so the by-id mark stays.
fn skipping_on_missing_license(src: String) -> String {
    src.replace("'', false, false)]", "'', true, false)]")
}

/// The pinned cell (SbiSubscriberByIdTests.al:276): the subscriber of the app under test written with the defaults runs as the
/// name form does, and marks nothing.
#[test]
fn a_test_reading_the_row_of_a_bare_id_install_subscriber_of_the_app_under_test_is_a_clean_pass() {
    let (o, flagged) = run("2000000010", false);
    assert!(matches!(o, Outcome::Pass) && !flagged, "{o:?}, flagged {flagged}");
}

#[test]
fn a_test_reading_the_row_of_a_bare_id_install_subscriber_with_other_skip_flags_is_flagged() {
    let apps = vec![app(
        "test",
        &[],
        skipping_on_missing_license(format!("{}{TEST}", installer("2000000010"))),
    )];
    let (o, flagged) = run_apps(
        apps,
        vec![al_sema::AppKind::Workspace],
        "ReadsRow",
        Assumption::SubscriberPublisherById,
    );
    assert!(matches!(o, Outcome::Pass) && flagged, "{o:?}, flagged {flagged}");
}

/// The probe measured a bare-id subscriber of the app under test only: one of a dependency app is a refused step, and every
/// test runs after it (ADR-083 owner answer 4). The subscriber did not insert its row, so this test fails and names it.
#[test]
fn a_bare_id_install_subscriber_of_a_dependency_is_a_refused_step_of_the_test() {
    let r = result_of(
        vec![
            app("test", &["lib"], TEST.into()),
            app("lib", &[], installer("2000000010")),
        ],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        "ReadsRow",
    );
    assert!(
        matches!(&r.outcome, Outcome::Fail(why) if why.contains("\nran after refused dependency subscriber (") && why.contains("2000000010")),
        "{:?}",
        r.outcome
    );
    assert!(
        r.assumptions.contains(&Assumption::RanAfterRefusedStep),
        "{:?}",
        r.assumptions
    );
}

/// Table "BI Seed Row" of a dependency app and its install codeunit that inserts row 3.
const SEEDER: &str = r#"
table 50240 "BI Seed Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50241 "BI Seeder"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var R: Record "BI Seed Row";
    begin
        R.Id := 3;
        R.Insert();
    end;
}
"#;

/// A bare-id install subscriber of the app under test that only deletes the dependency's row, and a test that sees the
/// table empty.
const DELETER: &str = r#"
codeunit 50242 "BI Deleter"
{
    [EventSubscriber(ObjectType::Codeunit, 2000000010, 'OnInstallAppPerCompany', '', false, false)]
    local procedure OnInstall()
    var R: Record "BI Seed Row";
    begin
        R.DeleteAll();
    end;
}
codeunit 50943 "BI Delete Tests"
{
    Subtype = Test;
    [Test] procedure SeesNoRow() var R: Record "BI Seed Row"; begin if not R.IsEmpty() then Error('row still there'); end;
}
"#;

/// The mark covers the tables the subscriber deletes from too.
#[test]
fn a_test_reading_a_table_a_bare_id_install_subscriber_emptied_is_flagged() {
    let apps = vec![
        app("test", &["lib"], skipping_on_missing_license(DELETER.into())),
        app("lib", &[], SEEDER.into()),
    ];
    let kinds = vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency];
    let (o, flagged) = run_apps(apps, kinds, "SeesNoRow", Assumption::SubscriberPublisherById);
    assert!(matches!(o, Outcome::Pass) && flagged, "{o:?}, flagged {flagged}");
}

#[test]
fn the_name_form_install_subscriber_keeps_an_unflagged_pass() {
    for dependency in [false, true] {
        let (o, flagged) = run(NAME, dependency);
        assert!(
            matches!(o, Outcome::Pass) && !flagged,
            "dependency {dependency}: {o:?}, flagged {flagged}"
        );
    }
}

/// A dependency app's codeunit with its own event, which the app under test's install code raises through `Raise`; the
/// app under test's subscriber to it, written as `publisher`, inserts the row a test reads. Corpus PR 2092
/// (SbiCodeunitTests.al:46) measured the raise during a test, not in install code (the open probe of
/// `by-id-codeunit-from-install`), so a test that reads the row is a flagged pass.
fn raised_in_install(publisher: &str) -> Vec<AppSource> {
    let lib = r#"
codeunit 50260 "BI Pub"
{
    procedure Raise() begin OnPing(); end;
    [IntegrationEvent(false, false)]
    local procedure OnPing() begin end;
}
"#;
    let test = format!(
        r#"
table 50261 "BI Ping Row"
{{
    fields {{ field(1; Id; Integer) {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
}}
codeunit 50262 "BI Ping Install"
{{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var P: Codeunit "BI Pub";
    begin
        P.Raise();
    end;
}}
codeunit 50263 "BI Ping Sub"
{{
    [EventSubscriber(ObjectType::Codeunit, {publisher}, 'OnPing', '', false, false)]
    local procedure OnPing()
    var R: Record "BI Ping Row";
    begin
        R.Id := 9;
        R.Insert();
    end;
}}
codeunit 50264 "BI Ping Tests"
{{
    Subtype = Test;
    [Test] procedure ReadsPing() var R: Record "BI Ping Row"; begin if not R.Get(9) then Error('no ping row'); end;
}}
"#
    );
    vec![app("test", &["lib"], test), app("lib", &[], lib.into())]
}

#[test]
fn a_test_reading_the_row_a_by_id_codeunit_event_subscriber_wrote_in_install_code_is_flagged() {
    let kinds = vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency];
    let (o, flagged) = run_apps(
        raised_in_install("50260"),
        kinds.clone(),
        "ReadsPing",
        Assumption::ByIdCodeunitFromInstall,
    );
    assert!(matches!(o, Outcome::Pass) && flagged, "{o:?}, flagged {flagged}");
    // The name form is the unflagged pass main has.
    let (o, flagged) = run_apps(
        raised_in_install("Codeunit::\"BI Pub\""),
        kinds,
        "ReadsPing",
        Assumption::ByIdCodeunitFromInstall,
    );
    assert!(matches!(o, Outcome::Pass) && !flagged, "{o:?}, flagged {flagged}");
}

/// A stand-in Base Application whose codeunit `BI Base Pub` raises its integration event through `Raise`, and an app under test
/// that raises it from the codeunit `raiser` (named `name`) and whose bare-id subscriber inserts the row `ReadsPing` reads.
fn base_application_raise(name: &str, raiser: &str) -> (Vec<AppSource>, Vec<al_sema::AppKind>, Vec<Manifest>) {
    let base = al_ir::BASE_APPLICATION_APP_ID;
    let lib = r#"
codeunit 50270 "BI Base Pub"
{
    procedure Raise() begin OnPing(); end;
    procedure RaiseIf(Yes: Boolean) begin if Yes then OnPing(); end;
    [IntegrationEvent(false, false)]
    local procedure OnPing() begin end;
}
"#;
    let test = format!(
        r#"
table 50271 "BI Ping Row"
{{
    fields {{ field(1; Id; Integer) {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
}}
codeunit 50272 "{name}"
{{
    {raiser}
}}
codeunit 50273 "BI Ping Sub"
{{
    [EventSubscriber(ObjectType::Codeunit, 50270, 'OnPing', '', false, false)]
    local procedure OnPing()
    var R: Record "BI Ping Row";
    begin
        R.Id := 9;
        if R.Insert() then;
    end;
}}
codeunit 50274 "BI Ping Tests"
{{
    Subtype = Test;
    [Test] procedure ReadsPing() var R: Record "BI Ping Row"; begin if not R.Get(9) then Error('no ping row'); end;
    [Test] procedure Unrelated() begin end;
    [Test] procedure BranchNotTaken() var P: Codeunit "BI Base Pub"; begin P.RaiseIf(false); end;
    [Test] procedure BranchTaken() var P: Codeunit "BI Base Pub"; begin P.RaiseIf(true); end;
    [Test] procedure RaisesPing() var P: Codeunit "BI Base Pub"; R: Record "BI Ping Row";
    begin
        P.Raise();
        if not R.Get(9) then Error('no ping row');
    end;
}}
"#
    );
    let microsoft = Manifest {
        publisher: "Microsoft".into(),
        ..Default::default()
    };
    (
        vec![app("test", &[base], test), app(base, &[], lib.into())],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        vec![Manifest::default(), microsoft],
    )
}

/// Raised during a test, the subscriber runs (`by-id-base-application-codeunit`). Raised from install code or from the code that
/// opens the company, no cell measures it: the raise refuses as before, so the row is not there and nothing marks the test.
#[test]
fn a_base_application_event_raised_outside_a_test_does_not_reach_a_bare_id_subscriber() {
    let (apps, kinds, manifests) = base_application_raise("BI Nothing", "");
    let r = result_with(apps, kinds, &manifests, "RaisesPing");
    assert!(
        matches!(r.outcome, Outcome::Pass) && r.assumptions.contains(&Assumption::ByIdBaseApplicationCodeunit),
        "{:?}, {:?}",
        r.outcome,
        r.assumptions
    );
    let install = r#"Subtype = Install;
    trigger OnInstallAppPerCompany() var P: Codeunit "BI Base Pub"; begin P.Raise(); end;"#;
    let database = r#"Subtype = Install;
    trigger OnInstallAppPerDatabase() var P: Codeunit "BI Base Pub"; begin P.Raise(); end;"#;
    let login = r#"[EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen() var P: Codeunit "BI Base Pub"; begin P.Raise(); end;"#;
    for (name, raiser) in [("BI Install", install), ("BI Database", database), ("BI Login", login)] {
        let (apps, kinds, manifests) = base_application_raise(name, raiser);
        let r = result_with(apps, kinds, &manifests, "ReadsPing");
        assert!(
            !matches!(r.outcome, Outcome::Pass),
            "{name}: {:?}, {:?}",
            r.outcome,
            r.assumptions
        );
        assert!(
            !r.assumptions.contains(&Assumption::ByIdCodeunitFromInstall),
            "{name}: {:?}",
            r.assumptions
        );
        // In a dependency app the refused install code does not run. Main has no code for the subscriber, so that code
        // writes none of its table. Login code that did not run stops every test on main.
        if name != "BI Login" {
            let (apps, kinds, manifests) = in_dependency(base_application_raise(name, raiser), "", OWN_ROW);
            let own = result_with(apps, kinds, &manifests, "OwnRow");
            assert!(matches!(own.outcome, Outcome::Pass), "{name}: {:?}", own.outcome);
        }
    }
    // The same walk after install code that was rolled back: BI A is refused at its raise and would have written "BI Hit
    // Row", BI B reads it and reaches the raise, BI C still runs.
    let chain = r#"
table 50281 "BI Hit Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50282 "BI A"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var P: Codeunit "BI Base Pub"; H: Record "BI Hit Row"; begin P.Raise(); H.Insert(); end;
}
codeunit 50283 "BI B"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var P: Codeunit "BI Base Pub"; H: Record "BI Hit Row";
    begin if H.Get(1) then; if H.Id = 1 then P.Raise(); end;
}
table 50284 "BI Later Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50287 "BI D"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var R: Record "BI Ping Row"; L: Record "BI Later Row";
    begin if R.Get(1) then; L.Id := 2; L.Insert(); end;
}
codeunit 50285 "BI C"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var L: Record "BI Later Row"; begin L.Id := 1; L.Insert(); end;
}
codeunit 50278 "BI Mark" { SingleInstance = true; var On: Boolean; procedure Set() begin On := true; end; }
"#;
    let later_test = r#"
codeunit 50286 "BI Later Tests"
{
    Subtype = Test;
    [Test] procedure Later() var L: Record "BI Later Row"; begin if not L.Get(1) or not L.Get(2) then Error('no later row'); end;
}
"#;
    let mut fixture = base_application_raise("BI Global", "");
    let src = &mut fixture.0[0].files[0].1;
    *src = src.replace(
        "R.Id := 9;\n        if R.Insert() then;",
        "R.Id := 9;\n        if R.Insert() then;\n        M.Set();",
    );
    *src = src.replace(
        "var R: Record \"BI Ping Row\";\n    begin\n        R.Id := 9;",
        "var R: Record \"BI Ping Row\"; M: Codeunit \"BI Mark\";\n    begin\n        R.Id := 9;",
    );
    let (apps, kinds, manifests) = in_dependency(fixture, chain, later_test);
    let later = result_with(apps, kinds, &manifests, "Later");
    assert!(
        matches!(later.outcome, Outcome::Pass),
        "rolled back: {:?}",
        later.outcome
    );
}

/// Code that opens the company writes the table the bare-id subscriber touches. A test that can reach the raise but does not
/// make it runs without an entry; one that makes it touches the table and is not run.
#[test]
fn a_company_open_write_refuses_a_test_only_when_it_raises_the_event() {
    let login = r#"[EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen() var R: Record "BI Ping Row"; begin R.Id := 1; if R.Insert() then; end;"#;
    let result = |test: &str| {
        let (apps, kinds, manifests) = base_application_raise("BI Login", login);
        result_with(apps, kinds, &manifests, test)
    };
    let entry = Assumption::ByIdBaseApplicationCodeunit;
    let not_taken = result("BranchNotTaken");
    assert!(
        matches!(not_taken.outcome, Outcome::Pass) && !not_taken.assumptions.contains(&entry),
        "{:?}, {:?}",
        not_taken.outcome,
        not_taken.assumptions
    );
    let taken = result("BranchTaken").outcome;
    assert!(
        matches!(&taken, Outcome::NotRun(why) if why.contains("read or wrote table BI Ping Row while it ran")),
        "{taken:?}"
    );
}

/// [`base_application_raise`] with its table, raiser and subscriber (and `lib_extra`) in a dependency app "lib", and `tests`
/// as the app under test.
fn in_dependency(
    (mut apps, _, _): (Vec<AppSource>, Vec<al_sema::AppKind>, Vec<Manifest>),
    lib_extra: &str,
    tests: &str,
) -> (Vec<AppSource>, Vec<al_sema::AppKind>, Vec<Manifest>) {
    let base = al_ir::BASE_APPLICATION_APP_ID;
    let source = std::mem::take(&mut apps[0].files[0].1);
    let (own, _) = source.split_once("codeunit 50274").expect("the fixture's tests");
    let lib = app("lib", &[base], format!("{own}{lib_extra}"));
    let microsoft = Manifest {
        publisher: "Microsoft".into(),
        ..Default::default()
    };
    (
        vec![app("test", &["lib", base], tests.into()), lib, apps.remove(1)],
        vec![
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Dependency,
            al_sema::AppKind::Dependency,
        ],
        vec![Manifest::default(), Manifest::default(), microsoft],
    )
}

const OWN_ROW: &str = r#"
codeunit 50276 "BI Own Row Tests"
{
    Subtype = Test;
    trigger OnRun() var R: Record "BI Ping Row"; begin R.Id := 7; R.Insert(); end;
    [Test] procedure OwnRow() var R: Record "BI Ping Row"; begin R.Get(7); end;
}
"#;

/// Only the call of a `[Test]` method serves the shape. The login code that sets WorkDate, the test runner's triggers around a
/// method and the test codeunit's own OnRun have no cell: the raise refuses there (al-runner issue 12997).
#[test]
fn a_base_application_event_raised_around_a_test_method_does_not_reach_a_bare_id_subscriber() {
    const RAISE: &str = r#"var P: Codeunit "BI Base Pub"; begin P.Raise(); end;"#;
    let work_date = format!(
        r#"codeunit 40 LogInManagement
{{
    procedure GetDefaultWorkDate(): Date
    {RAISE}
}}"#
    );
    let runner = |trigger: &str, result: &str| {
        format!(
            r#"codeunit 50275 "BI Runner"
{{
    Subtype = TestRunner;
    trigger OnRun() begin Codeunit.Run(50274); Codeunit.Run(50276); end;
    trigger {trigger}(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; Permissions: TestPermissions{result}
    {RAISE}
}}"#
        )
    };
    let before = runner("OnBeforeTestRun", "): Boolean").replace("P.Raise(); end;", "P.Raise(); exit(true); end;");
    let after = runner("OnAfterTestRun", "; Success: Boolean)");
    let on_run = format!(
        r#"codeunit 50276 "BI OnRun Tests"
{{
    Subtype = Test;
    trigger OnRun()
    {RAISE}
    [Test] procedure OnRunRow() var R: Record "BI Ping Row"; begin if not R.Get(9) then Error('no ping row'); end;
}}"#
    );
    // A data source's GetTestCase runs before the method. It may not write, so this case's subscriber sets a global.
    let data = String::from(
        r#"interface ITestContext { }
interface ITestDataSource
{
    procedure ListTestCases(Set: Text; context: DataSourceContext): List of [Text];
    procedure GetTestCase(Set: Text; Index: Integer; Id: Text; context: DataSourceContext): Interface ITestContext;
}
codeunit 50277 "BI Case" implements ITestContext { }
codeunit 50278 "BI Mark" { SingleInstance = true; var On: Boolean;
    procedure Set() begin On := true; end; procedure Get(): Boolean begin exit(On); end; }
codeunit 50279 "BI Source" implements ITestDataSource
{
    procedure ListTestCases(Set: Text; context: DataSourceContext): List of [Text]
    var Cases: List of [Text];
    begin Cases.Add('one'); exit(Cases); end;
    procedure GetTestCase(Set: Text; Index: Integer; Id: Text; context: DataSourceContext): Interface ITestContext
    var C: Codeunit "BI Case"; P: Codeunit "BI Base Pub";
    begin P.Raise(); exit(C); end;
}
codeunit 50280 "BI Data Tests"
{
    Subtype = Test;
    [TestDataSource(50279, 'Set')] procedure Row(Context: Interface ITestContext)
    var M: Codeunit "BI Mark";
    begin if not M.Get() then Error('not marked'); end;
}"#,
    );
    let cases = [
        ("GetTestCase", data, None, "Row[one]"),
        ("WorkDate", work_date, None, "ReadsPing"),
        ("OnBeforeTestRun", before, Some(50275), "ReadsPing"),
        ("OnAfterTestRun", after, Some(50275), "Unrelated"),
        ("OnRun", on_run, None, "OnRunRow"),
    ];
    for (name, extra, test_runner, test) in cases {
        let (mut apps, kinds, manifests) = base_application_raise("BI Nothing", "");
        apps[0].files.push(("extra.al".into(), extra));
        if name == "GetTestCase" {
            let mark = r#"var M: Codeunit "BI Mark"; begin M.Set(); end;"#;
            let src = &mut apps[0].files[0].1;
            let (head, tail) = src
                .split_once("var R: Record \"BI Ping Row\";\n    begin")
                .expect("the subscriber");
            let (_, rest) = tail.split_once("if R.Insert() then;\n    end;").expect("its insert");
            *src = format!("{head}{mark}{rest}");
        }
        let options = RunOptions {
            test_runner: test_runner.map_or(TestRunner::default(), TestRunner::Codeunit),
            ..RunOptions::default()
        };
        let r = result_in(apps, kinds, &manifests, test, &options);
        assert!(
            !matches!(r.outcome, Outcome::Pass),
            "{name}: {:?}, {:?}",
            r.outcome,
            r.assumptions
        );
    }
}
