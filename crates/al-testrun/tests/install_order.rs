//! BC installs apps one at a time in dependency order. While an app installs, only the apps installed before it and the app
//! itself are installed: subscribers of an app installed later do not run, and `NavApp.GetModuleInfo` does not find that app.
//! Measured on BC 29 (corpus branch al-runtime-rs-staging-y3: corpus:"LT Y3 XA Install",
//! corpus:"LT Y3 XA Self Subs", corpus:"LT Y3 XB Install", corpus:"LT Y3 XB Subs",
//! corpus:"LT Install Order Subscribers"/InstallOfA_SubscribersOfDependentApps, corpus:"LT Install Order Subscribers"/InstallOfA_SeesDependentApp, corpus:"LT Install Order Subscribers"/InstallOfB_Subscribers, corpus:"LT Install Order Subscribers"/TestTime_Subscribers): during XApp A's install only A's own subscribers ran, for its integration event and for
//! the OnAfterInsertEvent of its table, and GetModuleInfo(B) was false; during B's install A's and B's ran, the main app's did
//! not; at test time all of them ran.
//!
//! Two apps with no dependency path between them install in the order of the sort of the run's list (ADR-082 decision
//! 2): the one listed first is installed while the other installs.

mod install_order_apps;

use al_testrun::runtime::CorpusRuntime;
use al_testrun::{CaseId, Outcome};
use install_order_apps::*;

#[test]
fn an_app_installing_sees_only_the_apps_installed_before_it() {
    assert_eq!(outcome(ordered(), "InstallSeesOnlyAppsInstalledBefore"), Outcome::Pass);
}

#[test]
fn at_test_time_every_subscriber_runs() {
    assert_eq!(outcome(ordered(), "AtTestTimeAllSubscribersRun"), Outcome::Pass);
}

/// C and B do not depend on each other. Listed before B, C installs before it: during B's install C's subscriber to A's
/// event runs (ADR-082 decision 2, the order of the sort: A, C, B, main). Listed after B, it does not
/// (`install_order_listed.rs`).
#[test]
fn an_unrelated_app_listed_earlier_is_installed_while_the_later_one_installs() {
    let apps = vec![
        app(A_ID, &[], A),
        app(C_ID, &[A_ID], C),
        app(B_ID, &[A_ID], B),
        app(MAIN_ID, &[A_ID, B_ID, C_ID], MAIN),
    ];
    assert_eq!(outcome(apps, "UnrelatedAppListedEarlierIsInstalled"), Outcome::Pass);
}

/// The table extension of an app with no dependency path to the installing app is active exactly when its app is listed
/// before it (ADR-082 decision 2; main refused the trigger as "install order not known").
#[test]
fn an_unrelated_table_extension_listed_earlier_is_active_while_the_later_app_installs() {
    const EXT: &str = r#"
tableextension 63100 ProbeExt extends Probe
{
    trigger OnAfterInsert()
    var
        E: Codeunit Events;
    begin
        E.Log('C-ext|' + Rec.K);
    end;
}
"#;
    let with_ext = |c_first: bool| {
        let c = app(C_ID, &[A_ID], &format!("{C}{EXT}"));
        let mut apps = vec![app(A_ID, &[], A), app(B_ID, &[A_ID], B)];
        apps.insert(if c_first { 1 } else { 2 }, c);
        apps.push(app(MAIN_ID, &[A_ID, B_ID, C_ID], MAIN));
        apps
    };
    assert_eq!(
        outcome(with_ext(true), "UnrelatedExtensionListedEarlierRan"),
        Outcome::Pass
    );
    assert_eq!(
        outcome(with_ext(false), "UnrelatedExtensionListedLaterDidNotRun"),
        Outcome::Pass
    );
}

/// The apps of the reverse-variant tests: C and B do not depend on each other, C is listed before B.
fn c_before_b() -> Vec<al_sema::workspace::AppSource> {
    vec![
        app(A_ID, &[], A),
        app(C_ID, &[A_ID], C),
        app(B_ID, &[A_ID], B),
        app(MAIN_ID, &[A_ID, B_ID, C_ID], MAIN),
    ]
}

/// Runs the apps of [`c_before_b`] (publisher `publisher`, `None`: no manifest, so Microsoft's) in the base variant and
/// in `order.installs=reverse`.
fn base_and_reverse(publisher: Option<&str>) -> Vec<CorpusRuntime> {
    use al_testrun::stability::{MethodOrder, Perturb};
    let manifests: Vec<al_testrun::runtime::Manifest> = publisher
        .map(|p| {
            vec![
                al_testrun::runtime::Manifest {
                    publisher: p.into(),
                    ..Default::default()
                };
                4
            ]
        })
        .unwrap_or_default();
    let perturbs = [
        Perturb::default(),
        Perturb {
            install_order: MethodOrder::Reverse,
            ..Default::default()
        },
    ];
    CorpusRuntime::try_run_variants(
        c_before_b(),
        vec![al_sema::AppKind::Workspace; 4],
        &manifests,
        &Default::default(),
        None,
        Default::default(),
        &[al_testrun::runtime::SuiteRun::everything()],
        &Default::default(),
        &perturbs,
        |_| {},
    )
    .expect("the run starts")
}

fn of(rt: &CorpusRuntime, test: &str) -> Outcome {
    rt.first_outcome(&CaseId {
        codeunit: 64001,
        name: test.into(),
    })
}

/// The stability variant `order.installs=reverse` (ADR-082 decision 3) installs the partner apps C and B the other way:
/// C, listed before B, installs after it there, so the test that needs C installed during B's install passes in the base
/// variant and fails in the reversed one. Dependency order stays (A first, main last).
#[test]
fn the_reversed_install_order_variant_flips_a_test_that_needs_the_listed_order() {
    let runs = base_and_reverse(Some("Partner"));
    assert_eq!(of(&runs[0], "UnrelatedAppListedEarlierIsInstalled"), Outcome::Pass);
    assert!(
        matches!(of(&runs[1], "UnrelatedAppListedEarlierIsInstalled"), Outcome::Fail(_)),
        "{:?}",
        of(&runs[1], "UnrelatedAppListedEarlierIsInstalled")
    );
    assert_eq!(of(&runs[1], "AtTestTimeAllSubscribersRun"), Outcome::Pass);
}

/// Microsoft's apps keep the declared order in `order.installs=reverse` (ADR-082 decision 3): a partner pipeline does not
/// order them. The variant cannot change anything here, so it is not run again: it reuses the base variant's results and
/// spends no time.
#[test]
fn the_reversed_install_order_variant_keeps_microsofts_apps_and_is_not_run_again() {
    let runs = base_and_reverse(None);
    assert_eq!(of(&runs[0], "UnrelatedAppListedEarlierIsInstalled"), Outcome::Pass);
    assert_eq!(of(&runs[1], "UnrelatedAppListedEarlierIsInstalled"), Outcome::Pass);
    assert_eq!(runs[1].phases.tests, std::time::Duration::ZERO);
    assert_eq!(runs[1].phases.baseline, std::time::Duration::ZERO);
}

/// The dependency apps install one at a time too: during A's install B's subscribers do not run, during B's they do.
#[test]
fn dependency_apps_install_one_at_a_time() {
    let apps = vec![
        app(MAIN_ID, &[A_ID, B_ID], MAIN),
        app(B_ID, &[A_ID], B),
        app(A_ID, &[], A),
    ];
    let kinds = vec![
        al_sema::AppKind::Workspace,
        al_sema::AppKind::Dependency,
        al_sema::AppKind::Dependency,
    ];
    let rt = CorpusRuntime::run_for_apps(apps, kinds, &[], &Default::default(), None, Default::default());
    let got = rt.first_outcome(&CaseId {
        codeunit: 64001,
        name: "InstallSeesOnlyAppsInstalledBefore".into(),
    });
    assert_eq!(got, Outcome::Pass);
}

/// A test-toolkit app (here with System Application Test Library's id) and an application app with no dependency path
/// between them: the application app installs first, the toolkit app after it (owner decision 2026-10-30, BcContainerHelper's
/// `Import-TestToolkitToBcContainer`). During the application app's install the toolkit's subscriber does not run; during the
/// toolkit's install the application app's subscriber runs. Nothing is refused.
#[test]
fn test_toolkit_apps_install_after_the_application_apps() {
    const TOOLKIT_ID: &str = "9856ae4f-d1a7-46ef-89bb-6ef056398228";
    const BASE_ID: &str = "55555555-5555-5555-5555-555555555555";
    // The application app: its own subscriber to A's event and an install codeunit that raises it.
    const BASE: &str = r#"
codeunit 65000 BaseSubs
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Events, 'OnPhase', '', false, false)]
    local procedure OnPhase(Phase: Text)
    var
        E: Codeunit Events;
    begin
        E.Log('Base-sub|' + Phase);
    end;
}
codeunit 65001 BaseInstall
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        E: Codeunit Events;
    begin
        E.Raise('base-install');
    end;
}
"#;
    const TOOLKIT: &str = r#"
codeunit 66000 KitSubs
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Events, 'OnPhase', '', false, false)]
    local procedure OnPhase(Phase: Text)
    var
        E: Codeunit Events;
    begin
        E.Log('Kit-sub|' + Phase);
    end;
}
codeunit 66001 KitInstall
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        E: Codeunit Events;
    begin
        E.Raise('kit-install');
    end;
}
"#;
    const MAIN_T: &str = r#"
codeunit 64001 T
{
    Subtype = Test;

    local procedure Expect(Entry: Text; Want: Boolean)
    var
        L: Record Log;
    begin
        if L.Get(Entry) <> Want then
            Error('%1: expected %2', Entry, Want);
    end;

    [Test]
    procedure ToolkitAfterApplication()
    begin
        Expect('Base-sub|base-install', true);
        Expect('Kit-sub|base-install', false);
        Expect('Base-sub|kit-install', true);
        Expect('Kit-sub|kit-install', true);
    end;
}
"#;
    // The toolkit app is listed first, so only the toolkit rule puts it after the application app.
    let apps = vec![
        app(MAIN_ID, &[A_ID, BASE_ID, TOOLKIT_ID], MAIN_T),
        app(TOOLKIT_ID, &[A_ID], TOOLKIT),
        app(BASE_ID, &[A_ID], BASE),
        app(A_ID, &[], A),
    ];
    let kinds = vec![
        al_sema::AppKind::Workspace,
        al_sema::AppKind::Dependency,
        al_sema::AppKind::Dependency,
        al_sema::AppKind::Dependency,
    ];
    let rt = CorpusRuntime::run_for_apps(apps, kinds, &[], &Default::default(), None, Default::default());
    let got = rt.first_outcome(&CaseId {
        codeunit: 64001,
        name: "ToolkitAfterApplication".into(),
    });
    assert_eq!(got, Outcome::Pass);
}

/// The table extension of an app installed later is not active while an earlier app installs: XApp A's install inserts a row
/// with Insert(true) and XApp B's OnBeforeInsert does not run on it nor does B's field InitValue apply; during B's own install
/// and at test time both do (corpus:"LT Y8 Install Order Tests"/Y8_LaterAppTableExtension_DuringEarlierInstall, fixtures
/// corpus:table:"LT Y8 XA Data" with corpus:"LT Y8 XA Install", and corpus:tableextension:"LT Y8 XB Data Ext" with corpus:"LT Y8 XB Install").
#[test]
fn a_later_apps_table_extension_is_not_active_during_an_earlier_install() {
    const XA: &str = r#"
table 65100 Data
{
    DataPerCompany = false;
    fields { field(1; "No."; Integer) { } field(2; Note; Text[50]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 65101 XaInstall
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase()
    var D: Record Data;
    begin
        D.Init(); D."No." := 1; D.Note := 'A'; D.Insert(true);
    end;
}
"#;
    const XB: &str = r#"
tableextension 65102 DataExt extends Data
{
    fields { field(65102; Mark; Text[10]) { InitValue = 'B init'; } }
    trigger OnBeforeInsert()
    begin
        Rec.Note := CopyStr(Rec.Note + '+BX', 1, MaxStrLen(Rec.Note));
    end;
}
codeunit 65103 XbInstall
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase()
    var D: Record Data;
    begin
        D.Init(); D."No." := 20; D.Note := 'B'; D.Insert(true);
    end;
}
"#;
    const T: &str = r#"
codeunit 64001 T
{
    Subtype = Test;
    [Test]
    procedure Rows()
    var D: Record Data; Tmp: Record Data temporary;
    begin
        D.Get(1);
        if (D.Note <> 'A') or (D.Mark <> '') then Error('row 1: %1 %2', D.Note, D.Mark);
        D.Get(20);
        if (D.Note <> 'B+BX') or (D.Mark <> 'B init') then Error('row 20: %1 %2', D.Note, D.Mark);
        Tmp.Init(); Tmp."No." := 99; Tmp.Note := 'T'; Tmp.Insert(true);
        if (Tmp.Note <> 'T+BX') or (Tmp.Mark <> 'B init') then Error('temp: %1 %2', Tmp.Note, Tmp.Mark);
    end;
}
"#;
    let apps = vec![
        app(A_ID, &[], XA),
        app(B_ID, &[A_ID], XB),
        app(MAIN_ID, &[A_ID, B_ID], T),
    ];
    assert_eq!(outcome(apps, "Rows"), Outcome::Pass);
}
