//! al-runner issue 6644, ADR-046 amendment 7 (owner, 2026-11-08) and ADR-082 (owner, 2026-12-01). Apps with no
//! dependency path between them have no order BC keeps (owner, 2026-10-30). The runner orders them as follows:
//!
//! 1. Microsoft's apps install before partner apps: a container's database comes from the artifact with Microsoft's
//!    apps installed, and the partner apps are published and installed into it afterwards. The reporter's E-Document
//!    shape (Microsoft's E-Document Install inserts a Job Queue Entry; a partner app with no dependency path to
//!    E-Document has a table extension on Job Queue Entry with an OnBeforeInsert trigger) runs: the partner app is not
//!    installed yet while E-Document installs.
//! 2. Within a group, apps with no dependency path between them install once each, in the order of the sort of the
//!    run's list (ADR-082 decision 2): the app listed first is installed while the other installs.

use al_sema::workspace::AppSource;
use al_testrun::compile_cache::CompileCache;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

const BASE_ID: &str = "10000000-0000-0000-0000-000000006644";
const EDOC_ID: &str = "20000000-0000-0000-0000-000000006644";
const PA_ID: &str = "30000000-0000-0000-0000-000000006644";
const PB_ID: &str = "40000000-0000-0000-0000-000000006644";
const MAIN_ID: &str = "90000000-0000-0000-0000-000000006644";

/// A Microsoft base app: Job Queue Entry with an enqueue codeunit, a log table, and a logger registry whose
/// OnRegister event hands its subscribers the registry as `var Sender` (System Application's "Telemetry Loggers").
const BASE: &str = r#"
table 70000 "JQ Entry"
{
    DataPerCompany = false;
    fields { field(1; "No."; Integer) { } field(2; Note; Text[50]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 70001 "Order Log"
{
    DataPerCompany = false;
    fields { field(1; Entry; Text[100]) { } }
    keys { key(PK; Entry) { Clustered = true; } }
}
table 70002 "Install Mark"
{
    DataPerCompany = false;
    fields { field(1; App; Text[30]) { } }
    keys { key(PK; App) { Clustered = true; } }
}
codeunit 70003 "JQ Enqueue"
{
    procedure Enqueue(No: Integer; Note: Text[50])
    var
        E: Record "JQ Entry";
    begin
        E.Init();
        E."No." := No;
        E.Note := Note;
        E.Insert(true);
    end;
}
codeunit 70004 "Loggers"
{
    SingleInstance = true;

    var
        Registered: List of [Text];

    procedure Register(Name: Text)
    begin
        Registered.Add(Name);
    end;

    procedure Count(): Integer
    begin
        exit(Registered.Count());
    end;

    procedure LogMessage(Msg: Text)
    var
        Self: Codeunit "Loggers";
    begin
        OnRegister(Self);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRegister(var Sender: Codeunit "Loggers")
    begin
    end;
}
codeunit 70005 "Marks"
{
    procedure Mark(App: Text)
    var
        M: Record "Install Mark";
    begin
        M.App := CopyStr(App, 1, 30);
        if M.Insert() then;
    end;

    procedure Log(Entry: Text)
    var
        L: Record "Order Log";
    begin
        L.Entry := CopyStr(Entry, 1, 100);
        if L.Insert() then;
    end;
}
"#;

/// Microsoft's E-Document stand-in: its install code enqueues a job queue entry.
const EDOC: &str = r#"
codeunit 71000 "EDoc Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Q: Codeunit "JQ Enqueue";
    begin
        Q.Enqueue(1, 'edoc');
    end;
}
"#;

/// A partner app with no dependency path to E-Document: a table extension with an OnBeforeInsert trigger on Job Queue
/// Entry.
const PARTNER_EXT: &str = r#"
tableextension 72000 "PX JQ Ext" extends "JQ Entry"
{
    trigger OnBeforeInsert()
    begin
        Rec.Note := CopyStr(Rec.Note + '+px', 1, MaxStrLen(Rec.Note));
    end;
}
"#;

/// Partner app A: its install code logs a message, whose OnRegister event reaches partner subscribers, then marks
/// that it ran.
const PA: &str = r#"
codeunit 73000 "PA Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Codeunit "Loggers";
        M: Codeunit "Marks";
    begin
        T.LogMessage('installed');
        M.Mark('A');
    end;
}
"#;

/// A partner app with no dependency path to A whose subscriber changes `Sender` only (registers its logger): the
/// database is the same in both orders.
fn registering(object: u32, name: &str) -> String {
    format!(
        r#"
codeunit {object} "{name} Logger Registration"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Loggers", 'OnRegister', '', false, false)]
    local procedure OnRegister(var Sender: Codeunit "Loggers")
    begin
        Sender.Register('{name}');
    end;
}}
"#
    )
}

/// A partner app with no dependency path to A whose subscriber writes a row: the database differs between the orders.
fn logging(object: u32, name: &str) -> String {
    format!(
        r#"
codeunit {object} "{name} Logging Subscriber"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Loggers", 'OnRegister', '', false, false)]
    local procedure OnRegister(var Sender: Codeunit "Loggers")
    var
        M: Codeunit "Marks";
    begin
        M.Log('{name} saw a logger');
    end;
}}
"#
    )
}

const TESTS: &str = r#"
codeunit 79000 "Order Tests"
{
    Subtype = Test;

    [Test]
    procedure EDocRowWithoutPartnerTrigger()
    var
        E: Record "JQ Entry";
    begin
        E.Get(1);
        if E.Note <> 'edoc' then
            Error('note %1', E.Note);
    end;

    [Test]
    procedure PartnerInstallRan()
    var
        M: Record "Install Mark";
    begin
        M.Get('A');
    end;

    [Test]
    procedure ReadsTheLog()
    var
        L: Record "Order Log";
    begin
        if L.IsEmpty() then
            Error('empty');
    end;
}
"#;

fn app(id: &str, name: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: name.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{name}.al"), src.into())],
    }
}

fn manifest(publisher: &str) -> Manifest {
    Manifest {
        unsourced: Default::default(),
        implied_dependencies: Vec::new(),
        propagate_dependencies: None,
        listed_dependencies: None,
        publisher: publisher.into(),
        version: "1.0.0.0".into(),
        resources: vec![],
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

/// Runs the test app (under test) over the dependency apps `deps` (id, name, publisher, dependencies, source), listed
/// in that order.
fn run(deps: Vec<(&str, &str, &str, Vec<&str>, String)>) -> CorpusRuntime {
    run_with(deps, &RunOptions::default())
}

fn run_with(deps: Vec<(&str, &str, &str, Vec<&str>, String)>, opts: &RunOptions) -> CorpusRuntime {
    let mut apps = Vec::new();
    let mut kinds = Vec::new();
    let mut manifests = Vec::new();
    let mut all = Vec::new();
    for (id, name, publisher, d, src) in &deps {
        apps.push(app(id, name, d, src));
        kinds.push(al_sema::AppKind::Dependency);
        manifests.push(manifest(publisher));
        all.push(*id);
    }
    apps.push(app(MAIN_ID, "Order Tests", &all, TESTS));
    kinds.push(al_sema::AppKind::Workspace);
    manifests.push(manifest("Partner"));
    CorpusRuntime::try_run_suites_with(
        apps,
        kinds,
        &manifests,
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the run starts")
}

fn outcome(rt: &CorpusRuntime, test: &str) -> Outcome {
    rt.first_outcome(&CaseId {
        codeunit: 79000,
        name: test.into(),
    })
}

fn base() -> (&'static str, &'static str, &'static str, Vec<&'static str>, String) {
    (BASE_ID, "Base", "Microsoft", vec![], BASE.into())
}

/// The reporter's E-Document shape: Microsoft's app installs before the partner app, so the partner's OnBeforeInsert
/// does not run on the row E-Document's install code inserts.
#[test]
fn microsoft_apps_install_before_partner_apps() {
    let rt = run(vec![
        base(),
        // The partner app is listed first, so only the Microsoft-first rule puts E-Document before it.
        (PB_ID, "Partner Ext", "Partner", vec![BASE_ID], PARTNER_EXT.into()),
        (EDOC_ID, "E-Document", "Microsoft", vec![BASE_ID], EDOC.into()),
    ]);
    assert_eq!(outcome(&rt, "EDocRowWithoutPartnerTrigger"), Outcome::Pass);
}

/// Two Microsoft apps with no dependency path between them install in list order (ADR-082 decision 2; main refused the
/// shape as "install order not known"). Listed first, the extension is installed while E-Document installs and its
/// OnBeforeInsert runs on E-Document's row; listed after, it does not.
#[test]
fn two_unrelated_microsoft_apps_install_in_list_order() {
    let ext = || {
        (
            PB_ID,
            "Microsoft Ext",
            "Microsoft",
            vec![BASE_ID],
            PARTNER_EXT.to_string(),
        )
    };
    let edoc = || (EDOC_ID, "E-Document", "Microsoft", vec![BASE_ID], EDOC.to_string());
    let ext_first = run(vec![base(), ext(), edoc()]);
    assert_eq!(
        outcome(&ext_first, "EDocRowWithoutPartnerTrigger"),
        Outcome::Fail("note edoc+px".into())
    );
    let edoc_first = run(vec![base(), edoc(), ext()]);
    assert_eq!(outcome(&edoc_first, "EDocRowWithoutPartnerTrigger"), Outcome::Pass);
}

/// Two partner apps whose installs meet (B's subscriber writes a row when A's install raises the event): each installs
/// once, in list order, and the run reports clean results (ADR-082 decision 2; main installed both orders, compared
/// them and refused the table that differed). B listed after A is not installed while A installs: the log stays empty.
/// B listed first is: its subscriber writes the log.
#[test]
fn partner_apps_whose_installs_meet_install_once_in_list_order() {
    let a = || (PA_ID, "Partner A", "Partner", vec![BASE_ID], PA.to_string());
    let b = || (PB_ID, "Partner B", "Partner", vec![BASE_ID], logging(74000, "PB"));
    let a_first = run(vec![base(), a(), b()]);
    assert_eq!(outcome(&a_first, "PartnerInstallRan"), Outcome::Pass);
    assert_eq!(outcome(&a_first, "ReadsTheLog"), Outcome::Fail("empty".into()));
    let b_first = run(vec![base(), b(), a()]);
    assert_eq!(outcome(&b_first, "PartnerInstallRan"), Outcome::Pass);
    assert_eq!(outcome(&b_first, "ReadsTheLog"), Outcome::Pass);
}

/// The corpus CI publishes its apps in an order that is not the order of their names, and its expected values were
/// recorded so (`RunOptions::published_in_order`, al-test-cli). With the compile cache, B listed before A is installed
/// while A installs, although "Partner A" sorts first; without the option the cache orders them by name.
#[test]
fn apps_listed_as_published_install_in_that_order_with_the_compile_cache() {
    let b_first = || {
        vec![
            base(),
            (PB_ID, "Partner B", "Partner", vec![BASE_ID], logging(74000, "PB")),
            (PA_ID, "Partner A", "Partner", vec![BASE_ID], PA.to_string()),
        ]
    };
    let dir = tempfile::tempdir().unwrap();
    let cached = |published_in_order| RunOptions {
        compile_cache: Some(CompileCache {
            dir: dir.path().to_path_buf(),
            require: false,
            rebuild: false,
            country: String::new(),
        }),
        published_in_order,
        ..Default::default()
    };
    let by_name = run_with(b_first(), &cached(false));
    assert_eq!(outcome(&by_name, "ReadsTheLog"), Outcome::Fail("empty".into()));
    let published = run_with(b_first(), &cached(true));
    assert_eq!(outcome(&published, "PartnerInstallRan"), Outcome::Pass);
    assert_eq!(outcome(&published, "ReadsTheLog"), Outcome::Pass);
}

/// Issue 6924's shape: many partner apps tied to one install by one event (a telemetry registration). Each installs once,
/// with no limit on their number (ADR-082 decision 2; ADR-079 refused more than three).
#[test]
fn many_partner_apps_tied_by_one_event_install_once_each() {
    let ids: Vec<String> = (0..20)
        .map(|i| format!("{:08x}-0000-0000-0000-000000006924", 0x8000_0000u32 + i))
        .collect();
    let names: Vec<String> = (0..20).map(|i| format!("P{i}")).collect();
    let mut deps = vec![base(), (PA_ID, "Partner A", "Partner", vec![BASE_ID], PA.into())];
    for i in 0..20 {
        deps.push((
            ids[i].as_str(),
            names[i].as_str(),
            "Partner",
            vec![BASE_ID],
            registering(74000 + i as u32 * 10, &names[i]),
        ));
    }
    let rt = run(deps);
    assert_eq!(outcome(&rt, "PartnerInstallRan"), Outcome::Pass);
}
