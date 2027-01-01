//! Where logins ran before the test session's, beside the publish of a partner app, for the login of a partner app that
//! changes isolated storage (al-runner issue 12677, assumption `partner-login-isolated-storage`; runner PR 12721, review
//! round 8): after Company-Initialize, at the publish of Microsoft's apps under test, and at the publish of the apps a
//! company recipe installs late.

use crate::partner_login_strict::{SYS, app, manifest};
use al_host::Environment;
use al_sema::AppKind::{Dependency, Workspace};
use al_testrun::Outcome;
use al_testrun::company_data::{CompanyData, CompanyStep};
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestResult};

/// A Guid, so that the login's app is one that can be looked up.
const PARTNER_ID: &str = "0c8b7e52-3f0a-4d3e-9a54-6f1d2b7c1267";

/// Company-Initialize with its event, and a codeunit that builds a company.
const COMPANY: &str = "
    table 60800 Company { fields { field(1; K; Code[10]) { } } }
    codeunit 2 \"Company-Initialize\" {
        trigger OnRun() var C: Record Company; begin C.K := 'INIT'; C.Insert(); OnCompanyInitialize(); end;
        [IntegrationEvent(false, false)] local procedure OnCompanyInitialize() begin end; }
    codeunit 60801 Builds { trigger OnRun() var C: Record Company; begin C.K := 'BUILT'; C.Insert(); end; }
    codeunit 60802 More { trigger OnRun() var C: Record Company; begin C.K := 'MORE'; C.Insert(); end; }";

/// Counts its logins once the company row `key` is there.
fn counts_after(key: &str) -> String {
    format!(
        "if C.Get('{key}') then if IsolatedStorage.Contains('Seen') then IsolatedStorage.Set('Again', '1')
            else IsolatedStorage.Set('Seen', '1');"
    )
}

/// The partner app whose login subscriber runs `login`, with the further objects `more`.
fn partner(more: &str, login: &str) -> String {
    format!(
        "{more} table 60900 Row {{ fields {{ field(1; K; Code[10]) {{ }} }} }}
        codeunit 60900 Pub {{ procedure Stage() T: Text begin if IsolatedStorage.Get('Stage', T) then; end; }}
        codeunit 60903 DepLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() var R: Record Row; C: Record Company; begin {login} end; }}"
    )
}

/// Install code that inserts the row `key` of the partner app.
fn installs(id: u32, key: &str) -> String {
    format!(
        "codeunit {id} Inst{id} {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var R: Record Row; begin R.K := '{key}'; R.Insert(); end; }}"
    )
}

/// The test codeunit, which reads isolated storage; its one test fails when the login's `Stage` is not `stage`.
fn reads(stage: &str) -> String {
    format!(
        "codeunit 60951 A {{ Subtype = Test; [Test] procedure A1() var Pub: Codeunit Pub; begin
            if IsolatedStorage.Contains('Unused') then; if Pub.Stage() <> '{stage}' then Error(Pub.Stage()); end; }}"
    )
}

/// One app: its id, its dependencies, its publisher, whether it is under test, its source.
type App<'a> = (&'a str, &'a [&'a str], &'a str, bool, &'a str);

/// The outcome of the one test of a run over `apps` and Microsoft's app `dep`.
fn outcome(apps: &[App], company: Option<CompanyData>) -> Outcome {
    result(apps, company).outcome
}

/// [`outcome`] with the assumptions the test carries.
fn result(apps: &[App], company: Option<CompanyData>) -> TestResult {
    let dep = format!("{SYS}{COMPANY}");
    let mut apps = apps.to_vec();
    apps.push(("dep", &[], "Microsoft", false, &dep));
    let manifests: Vec<_> = apps.iter().map(|a| manifest(a.2)).collect();
    let rt = CorpusRuntime::try_run_suites_with(
        apps.iter().map(|(id, deps, _, _, src)| app(id, deps, src)).collect(),
        apps.iter().map(|a| if a.3 { Workspace } else { Dependency }).collect(),
        &manifests,
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            company_data: company,
            ..Default::default()
        },
    )
    .expect("the run starts");
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    result.clone()
}

/// The outcome beside a partner dependency app with `login`; the app under test `main` is `publisher`'s.
fn beside(publisher: &str, login: &str, main: &str) -> Outcome {
    let partner = partner("", login);
    outcome(
        &[
            ("main", &[PARTNER_ID, "dep"], publisher, true, main),
            (PARTNER_ID, &["dep"], "Probe", false, &partner),
        ],
        None,
    )
}

fn assert_not_run(got: &Outcome, what: &str) {
    assert!(
        matches!(got, Outcome::NotRun(why) if why.contains("changed isolated storage, which this test codeunit can read")),
        "{what}: {got:?}"
    );
}

/// A company recipe that installs only Microsoft's app `dep` before it builds the company.
fn late_company() -> CompanyData {
    CompanyData {
        codeunit: 60801,
        name: "Builds".into(),
        resources: None,
        identity: "test".into(),
        environment: None,
        installed_first: Some(vec!["dep".into()]),
        method: None,
        more_steps: Vec::new(),
        no_client: false,
        evaluation_company: false,
    }
}

// Company-Initialize writes the row after the partner app's own publish, so only a login after it counts.
#[test]
fn a_login_that_counts_once_company_initialize_ran() {
    for publisher in ["Microsoft", "Me"] {
        assert_not_run(&beside(publisher, &counts_after("INIT"), &reads("")), publisher);
    }
    // One that stores the same at each login is settled there.
    let anew = "if C.Get('INIT') then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    for publisher in ["Microsoft", "Me"] {
        assert_eq!(beside(publisher, anew, &reads("ready")), Outcome::Pass, "{publisher}");
    }
}

// The same for a row of an OnCompanyInitialize subscriber of the partner app itself.
#[test]
fn a_login_that_counts_once_a_company_initialize_subscriber_ran() {
    let subscriber = "codeunit 60905 OnInit {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company-Initialize\", 'OnCompanyInitialize', '', false, false)]
        local procedure I() var C: Record Company; begin C.K := 'SUB'; C.Insert(); end; }";
    let partner = partner(subscriber, &counts_after("SUB"));
    let apps: [App; 2] = [
        ("main", &[PARTNER_ID, "dep"], "Microsoft", true, &reads("")),
        (PARTNER_ID, &["dep"], "Probe", false, &partner),
    ];
    assert_not_run(&outcome(&apps, None), "subscriber");
}

// And for a row of the install code of Microsoft's app under test.
#[test]
fn a_login_that_counts_once_microsofts_app_under_test_is_installed() {
    let login = "if R.Get('SETUP') then if IsolatedStorage.Contains('Seen') then IsolatedStorage.Set('Again', '1')
        else IsolatedStorage.Set('Seen', '1');";
    let main = format!("{} {}", installs(60950, "SETUP"), reads(""));
    assert_not_run(&beside("Microsoft", login, &main), "install code");
}

// The login of an app's install session meets the data before its install code. What it stores only there is the same at any
// number of logins, so it is served; a login that counts there is not settled, though the final data shows no login of it.
#[test]
fn a_login_between_two_steps() {
    let stores = "IsolatedStorage.Set('Stage', 'between')";
    let counts = "if IsolatedStorage.Contains('Seen') then IsolatedStorage.Set('Again', '1')
        else IsolatedStorage.Set('Seen', '1')";
    // `At` makes the test session's login change an entry, which it has to for the codeunit to be judged here.
    let at_login = "IsolatedStorage.Set('At', Format(CurrentDateTime(), 0, 9));";
    let login = |at: &str, does: &str| format!("if {at} then begin {does}; end; {at_login}");
    // After Company-Initialize.
    let after_init = "C.Get('INIT') and not R.Get('SETUP')";
    let main = |stage: &str| format!("{} {}", installs(60950, "SETUP"), reads(stage));
    for publisher in ["Microsoft", "Me"] {
        let got = beside(publisher, &login(after_init, stores), &main("between"));
        assert_eq!(got, Outcome::Pass, "{publisher}");
        assert_not_run(&beside(publisher, &login(after_init, counts), &main("")), publisher);
    }
    // Between the installs of two of Microsoft's apps under test.
    let two_apps = |does: &str, stage: &str| {
        let partner = partner("", &login("R.Get('ONE') and not R.Get('TWO')", does));
        let one = installs(60950, "ONE");
        let two = format!("{} {}", installs(60960, "TWO"), reads(stage));
        let apps: [App; 3] = [
            ("two", &["one", PARTNER_ID, "dep"], "Microsoft", true, &two),
            ("one", &[PARTNER_ID, "dep"], "Microsoft", true, &one),
            (PARTNER_ID, &["dep"], "Probe", false, &partner),
        ];
        outcome(&apps, None)
    };
    assert_eq!(two_apps(stores, "between"), Outcome::Pass);
    assert_not_run(&two_apps(counts, ""), "two apps under test");
}

// A company recipe installs the login's app late, and the app has no install code.
#[test]
fn a_login_of_a_late_app_without_install_code() {
    let late = |login: &str, more: &[App], stage: &str| {
        let partner = partner("", login);
        let main = reads(stage);
        let mut apps: Vec<App> = vec![("main", &[PARTNER_ID, "dep"], "Microsoft", true, &main)];
        apps.extend(more);
        apps.push((PARTNER_ID, &["dep"], "Probe", false, &partner));
        outcome(&apps, Some(late_company()))
    };
    let counts = "if IsolatedStorage.Contains('Seen') then IsolatedStorage.Set('Again', '1')
        else IsolatedStorage.Set('Seen', '1');";
    assert_not_run(&late(counts, &[], ""), "counts");
    let anew = "if C.Get('BUILT') then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    assert_eq!(late(anew, &[], "ready"), Outcome::Pass);
    // What it stores once, before the next late app is installed.
    let once = "if not IsolatedStorage.Contains('Stage') then if R.Get('SETUP') then
        IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let setup = installs(60970, "SETUP");
    let next: App = ("next", &[PARTNER_ID, "dep"], "Probe", false, &setup);
    assert_not_run(&late(once, &[next], "ready"), "once");
}

// A partner app that one of Microsoft's dependency apps needs installs among Microsoft's, where the replay has no point.
#[test]
fn a_login_of_an_app_that_installs_among_microsofts() {
    let once = "if not IsolatedStorage.Contains('Stage') then if R.Get('SETUP') then
        IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
    let (partner, needs, main) = (partner("", once), installs(60970, "SETUP"), reads("ready"));
    let apps: [App; 3] = [
        ("main", &["needs", PARTNER_ID, "dep"], "Me", true, &main),
        ("needs", &[PARTNER_ID, "dep"], "Microsoft", false, &needs),
        (PARTNER_ID, &["dep"], "Probe", false, &partner),
    ];
    assert_not_run(&outcome(&apps, None), "among Microsoft's");
}

// A recipe of two steps: a login meets the data between them too.
#[test]
fn a_login_between_two_steps_of_a_company_recipe() {
    let recipe = || CompanyData {
        installed_first: None,
        more_steps: vec![CompanyStep {
            codeunit: 60802,
            name: "More".into(),
            method: None,
        }],
        ..late_company()
    };
    let got = |does: &str, stage: &str| {
        let login = format!(
            "if C.Get('BUILT') and not C.Get('MORE') then begin {does}; end;
            IsolatedStorage.Set('At', Format(CurrentDateTime(), 0, 9));"
        );
        let (partner, main) = (partner("", &login), reads(stage));
        let apps: [App; 2] = [
            ("main", &[PARTNER_ID, "dep"], "Me", true, &main),
            (PARTNER_ID, &["dep"], "Probe", false, &partner),
        ];
        outcome(&apps, Some(recipe()))
    };
    // One that stores the same at each login, and again after the last step.
    let anew =
        "IsolatedStorage.Set('Stage', 'between') end; if C.Get('MORE') then begin IsolatedStorage.Set('Stage', 'done')";
    assert_eq!(got(anew, "done"), Outcome::Pass);
    // What it stores only between the steps is not in the run's own data: no login of the run was there.
    assert_not_run(
        &got("IsolatedStorage.Set('Stage', 'between')", "between"),
        "only between",
    );
    let counts = "if IsolatedStorage.Contains('Seen') then IsolatedStorage.Set('Again', '1')
        else IsolatedStorage.Set('Seen', '1')";
    assert_not_run(&got(counts, ""), "between two steps");
}

// A company built on another kind of server than the tests run on: the logins aside have the tests' kind only.
#[test]
fn a_recipe_on_another_server_kind() {
    let got = |environment| {
        let login =
            "if C.Get('BUILT') then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');";
        let (partner, main) = (partner("", login), reads("ready"));
        let apps: [App; 2] = [
            ("main", &[PARTNER_ID, "dep"], "Microsoft", true, &main),
            (PARTNER_ID, &["dep"], "Probe", false, &partner),
        ];
        let company = CompanyData {
            environment,
            ..late_company()
        };
        outcome(&apps, Some(company))
    };
    assert_eq!(got(Some(Environment::Saas)), Outcome::Pass);
    assert_not_run(&got(Some(Environment::OnPrem)), "built on premises");
}

// BC keeps no order for two partner apps with no dependency path between them (ADR-082): a codeunit served beside them is a
// flagged pass, also when no call of its own reads an entry the login changed.
#[test]
fn a_codeunit_served_beside_two_independent_partner_apps_is_flagged() {
    const OTHER: &str = "5d0e7a2c-1f4b-4b6a-8c1d-2f3a9e7b4c55";
    let got = |other_needs: &[&str]| {
        let partner = partner("", "IsolatedStorage.Set('At', 'x');");
        let main = reads("");
        let apps: [App; 3] = [
            ("main", &[OTHER, PARTNER_ID, "dep"], "Microsoft", true, &main),
            (OTHER, other_needs, "Probe", false, "codeunit 60990 Other { }"),
            (PARTNER_ID, &["dep"], "Probe", false, &partner),
        ];
        let result = result(&apps, None);
        assert_eq!(result.outcome, Outcome::Pass);
        result.assumptions.iter().map(|a| a.info().id).collect::<Vec<_>>()
    };
    assert_eq!(got(&["dep"]), ["partner-login-isolated-storage"]);
    assert_eq!(got(&[PARTNER_ID, "dep"]), Vec::<&str>::new());
}
