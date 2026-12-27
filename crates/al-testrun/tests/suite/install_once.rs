//! The install code of an app with no dependency app runs once per run when what it left is only what a codeunit's
//! session can start from (al-runner issue 8144, al-testrun `install_once.rs`, al-vm `Session::install_left`). Install
//! code that leaves any other session state keeps running in each test codeunit's session, as before: every case below
//! gives that run's answer and counts one install run per codeunit, as that run does (the first codeunit's session is the
//! one the install code ran in to find out).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::memory::MemoryBudget;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};
use std::sync::Arc;

fn manifest(target: &str) -> Manifest {
    Manifest {
        links: Default::default(),
        unsourced: Default::default(),
        implied_dependencies: Vec::new(),
        propagate_dependencies: None,
        listed_dependencies: None,
        publisher: "Me".into(),
        version: "1.0.0.0".into(),
        resources: vec![],
        include_source: false,
        target: target.into(),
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

/// The app alone (no dependency app, so no install baseline runs) under `opts`.
fn run_with(src: &str, target: &str, opts: &RunOptions) -> CorpusRuntime {
    CorpusRuntime::try_run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[manifest(target)],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the run starts")
}

/// [`run_with`] with the platform's System app, which declares the Event Subscription table, under the default options.
fn run_with_system(src: &str) -> CorpusRuntime {
    let bytes = std::fs::read(al_testfiles::system_app()).expect("System.app");
    let system = al_deps::package::read_package(&bytes).expect("System.app reads").1;
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    CorpusRuntime::try_run_suites_with(
        vec![
            AppSource {
                id: "main".into(),
                name: "main".into(),
                dependencies: vec![platform.into()],
                files: vec![("main.al".into(), src.to_string())],
            },
            AppSource {
                id: platform.into(),
                name: "System".into(),
                dependencies: vec![],
                files: system,
            },
        ],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        &[manifest(""), manifest("")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("the run starts")
}

/// Every test's failure text, by codeunit.
fn failures(rt: &CorpusRuntime) -> Vec<(u32, String)> {
    let mut v: Vec<(u32, String)> = rt
        .results()
        .iter()
        .map(|r| match &r.outcome {
            Outcome::Fail(m) => (r.codeunit, m.clone()),
            other => (r.codeunit, format!("not a failure: {other:?}")),
        })
        .collect();
    v.sort();
    v
}

const ROW: &str = "table 60500 \"Io Row\" { fields { field(1; Code; Code[20]) { } field(2; Value; Text[2048]) { } field(3; Pic; Media) { } field(4; Pics; MediaSet) { } field(5; B; Blob) { } field(6; G; Guid) { } } keys { key(PK; Code) { } } }";

/// Install code `install` (the body of OnInstallAppPerCompany, with locals `locals`), then two test codeunits whose test
/// fails with `Error(<read>)`; `on_run`: the codeunit's OnRun sets the global `Saw` first, which `read` may use.
fn app(locals: &str, install: &str, on_run: &str, read: &str) -> String {
    let tests: String = [60510, 60511]
        .iter()
        .map(|id| {
            format!(
                "codeunit {id} \"Io T{id}\" {{ Subtype = Test; var Saw: Text;
                    trigger OnRun() begin {on_run} end;
                    [Test] procedure Reads() var S: Record \"Io Row\"; T2: Record \"Io Row\" temporary; OS: OutStream; Ok: Boolean;
                    begin Error({read}); end; }}\n"
            )
        })
        .collect();
    format!(
        "{ROW}
        codeunit 60501 \"Io Installer\" {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record \"Io Row\"; T: Record \"Io Row\" temporary; OS: OutStream; IStr: InStream; {locals}
            begin {install} end; }}
        codeunit 60502 \"Io Try\" {{ [TryFunction] procedure Fails() begin Error('install-try-error'); end; }}
        codeunit 60503 \"Io Task\" {{ trigger OnRun() begin end; }}
        {tests}"
    )
}

/// Runs `src` and checks that both test codeunits fail with `want` and that the install code ran once per codeunit, as on a
/// run that runs it in each codeunit's session: the session it ran in to find out that a codeunit's session cannot start
/// from what it left is the first codeunit's session. `left`: the first session field the install code left other than a
/// new session holds it, which the `--timings` line names.
fn keeps_install_per_codeunit(src: &str, target: &str, want: &str, left: &str) {
    let rt = run_with(src, target, &RunOptions::default());
    let got = failures(&rt);
    assert_eq!(
        got,
        vec![(60510, want.to_string()), (60511, want.to_string())],
        "{got:?}"
    );
    assert_eq!(rt.phases.install_runs, 2, "{got:?}");
    assert_eq!(
        install_line(&rt).as_deref(),
        Some(&*format!(
            "install code: ran 2 times for the test codeunits; first reason noted that its run cannot be shared: it left `{left}` not as a new session holds it"
        )),
        "{got:?}"
    );
}

/// The `--timings` line on why the install code ran again for a test codeunit; `None` when it ran at most once.
pub(crate) fn install_line(rt: &CorpusRuntime) -> Option<String> {
    let lines = rt.phases.baseline_line().unwrap_or_default();
    lines
        .lines()
        .find(|l| l.starts_with("install code:"))
        .map(str::to_string)
}

const MEDIA_IN: &str = "T.B.CreateOutStream(OS); OS.WriteText('picture-bytes'); T.B.CreateInStream(IStr);";

#[test]
fn install_code_that_imports_a_media_set_runs_per_codeunit() {
    let install = format!("{MEDIA_IN} S.Code := 'SET'; S.Pics.ImportStream(IStr, 'set'); S.Insert();");
    let src = app("", &install, "", "'x'").replace(
        "begin Error('x'); end; }",
        "begin S.Get('SET'); Error('count=%1', S.Pics.Count()); end; }",
    );
    keeps_install_per_codeunit(&src, "", "count=1", "media.objects");
}

#[test]
fn install_code_that_imports_a_media_runs_per_codeunit() {
    let install = format!("{MEDIA_IN} S.Code := 'PIC'; S.Pic.ImportStream(IStr, 'pic'); S.Insert();");
    let src = app("", &install, "", "'x'").replace(
        "begin Error('x'); end; }",
        "begin S.Get('PIC'); T2.B.CreateOutStream(OS); Ok := S.Pic.ExportStream(OS); Error('exported=%1 len=%2', Ok, T2.B.Length()); end; }",
    );
    keeps_install_per_codeunit(&src, "", "exported=Yes len=13", "media.objects");
}

#[test]
fn install_code_that_encrypts_runs_per_codeunit() {
    let src = app(
        "",
        "S.Code := 'ENC'; S.Value := Encrypt('secret'); S.Insert();",
        "",
        "'x'",
    )
    .replace(
        "begin Error('x'); end; }",
        "begin S.Get('ENC'); Error('plain=%1', Decrypt(S.Value)); end; }",
    );
    keeps_install_per_codeunit(&src, "", "plain=secret", "encrypted");
}

#[test]
fn install_code_that_deletes_the_encryption_key_runs_per_codeunit() {
    let src = app(
        "",
        "if EncryptionKeyExists() then DeleteEncryptionKey();",
        "",
        "StrSubstNo('keyexists=%1 enabled=%2', EncryptionKeyExists(), EncryptionEnabled())",
    );
    keeps_install_per_codeunit(&src, "", "keyexists=No enabled=No", "encryption_key");
}

#[test]
fn install_code_that_creates_a_file_runs_per_codeunit() {
    let src = app(
        "F: File;",
        "F.TextMode(true); F.Create(TemporaryPath() + 'io8153.txt'); F.Write('x'); F.Close();",
        "",
        "StrSubstNo('exists=%1', Exists(TemporaryPath() + 'io8153.txt'))",
    );
    keeps_install_per_codeunit(&src, "OnPrem", "exists=Yes", "host");
}

#[test]
fn install_code_that_schedules_a_task_runs_per_codeunit() {
    let src = app(
        "",
        "S.Code := 'TASK'; S.G := TaskScheduler.CreateTask(Codeunit::\"Io Task\", 0, false, CompanyName(), CurrentDateTime() + 3600000); S.Insert();",
        "",
        "'x'",
    )
    .replace(
        "begin Error('x'); end; }",
        "begin S.Get('TASK'); Error('task=%1', TaskScheduler.TaskExists(S.G)); end; }",
    );
    keeps_install_per_codeunit(&src, "", "task=Yes", "tasks");
}

#[test]
fn install_code_that_registers_a_table_connection_runs_per_codeunit() {
    let src = app(
        "",
        "RegisterTableConnection(TableConnectionType::CRM, 'ioconn', '@@test@@');",
        "",
        "StrSubstNo('conn=%1', HasTableConnection(TableConnectionType::CRM, 'ioconn'))",
    );
    keeps_install_per_codeunit(&src, "", "conn=Yes", "crm_stores");
}

/// Install code whose try function failed leaves the last error AL code reads; each codeunit's session starts with it, as
/// when the install code ran there, and the install code runs once. No corpus case shows this; the source is main's
/// per-codeunit install run.
#[test]
fn install_code_whose_try_function_failed_runs_once_per_run() {
    let src = app(
        "Try: Codeunit \"Io Try\";",
        "if Try.Fails() then;",
        "Saw := GetLastErrorText();",
        "StrSubstNo('last=[%1]', Saw)",
    );
    let rt = run_with(&src, "", &RunOptions::default());
    let got = failures(&rt);
    let want = "last=[install-try-error]".to_string();
    assert_eq!(got, vec![(60510, want.clone()), (60511, want)], "{got:?}");
    assert_eq!(install_line(&rt), None, "the install code ran once");
    assert_eq!(rt.phases.install_runs, 1);
}

/// Install code the runner refuses (a language id it cannot run) or that fails with an AL error leaves only the
/// diagnostics of the refusal (`fault_site`, `error_raised_in`: AL code never reads them), so the codeunits still share
/// the one install run.
fn shares_install_run(install: &str) {
    let src = app("", install, "", "'x'");
    let rt = run_with(&src, "", &RunOptions::default());
    let got = failures(&rt);
    // The tests run after the refused routine and say so (ADR-083 decision 2) below their own failure text.
    let own: Vec<(u32, &str)> = got
        .iter()
        .map(|(c, m)| (*c, m.split('\n').next().unwrap_or_default()))
        .collect();
    assert_eq!(own, vec![(60510, "x"), (60511, "x")], "{got:?}");
    assert_eq!(rt.phases.install_runs, 1, "{got:?}");
    assert_eq!(install_line(&rt), None, "the install code ran once");
}

#[test]
fn a_refused_install_routine_still_shares_the_install_run() {
    shares_install_run("GlobalLanguage(-5);");
}

#[test]
fn an_install_routine_that_failed_with_an_error_still_shares_the_install_run() {
    shares_install_run("Error('stop');");
}

/// The neighbor: a refused routine that follows a caught error of install code. The caught error is the last error AL
/// code reads, and it is carried to each codeunit's session (`InstallLeft::last_error`); the refusal does not replace it.
#[test]
fn a_refused_install_routine_after_a_caught_error_carries_the_caught_error() {
    let src = app(
        "Try: Codeunit \"Io Try\";",
        "if Try.Fails() then; GlobalLanguage(-5);",
        "Saw := GetLastErrorText();",
        "StrSubstNo('last=[%1]', Saw)",
    );
    let rt = run_with(&src, "", &RunOptions::default());
    let got = failures(&rt);
    let own: Vec<(u32, &str)> = got
        .iter()
        .map(|(c, m)| (*c, m.split('\n').next().unwrap_or_default()))
        .collect();
    assert_eq!(
        own,
        vec![(60510, "last=[install-try-error]"), (60511, "last=[install-try-error]")],
        "{got:?}"
    );
    assert_eq!(rt.phases.install_runs, 1, "{got:?}");
}

#[test]
fn install_code_that_sets_the_application_area_runs_per_codeunit() {
    let src = app(
        "",
        "ApplicationArea('#IoArea');",
        "Saw := ApplicationArea();",
        "StrSubstNo('area=[%1]', Saw)",
    );
    keeps_install_per_codeunit(&src, "", "area=[#IoArea]", "application_areas");
}

#[test]
fn install_code_that_reseeds_random_runs_per_codeunit() {
    let src = app(
        "",
        "Randomize(42);",
        "Saw := Format(Random(100000));",
        "StrSubstNo('rnd=%1', Saw)",
    );
    keeps_install_per_codeunit(&src, "", "rnd=66811", "randomized_with_seed");
}

/// A seeding helper: a procedure of another codeunit that declares a Record local and inserts a row through it.
const SEEDER: &str = "codeunit 60508 \"Io Seeder\" {
        procedure Seed() var R: Record \"Io Row\"; begin R.Code := 'SEED'; R.Insert(); end; }";

/// Issue 9227: install code that calls a procedure declaring a Record local runs once for the run. The record that
/// local held is gone when the install code ends, so a codeunit's session can start from what it left.
#[test]
fn install_code_that_calls_a_procedure_with_a_record_local_runs_once_per_run() {
    let src = app(
        "D: Codeunit \"Io Seeder\";",
        "D.Seed();",
        "",
        "StrSubstNo('rows=%1', S.Count())",
    );
    let rt = run_with(&format!("{src}\n{SEEDER}"), "", &RunOptions::default());
    let got = failures(&rt);
    let want = "rows=1".to_string();
    assert_eq!(got, vec![(60510, want.clone()), (60511, want)], "{got:?}");
    assert_eq!(rt.phases.install_runs, 1, "{got:?}");
    assert_eq!(install_line(&rt), None, "the install code ran once");
}

/// The neighbor of issue 9227: a record in a SingleInstance codeunit's global does not outlive the install code either.
/// The test session does not see the SingleInstance state of the install run (al-testrun `install.rs`,
/// corpus:"LT V Platform Event Tests"/EventLog_RowsWrittenBeforeTheTestSessionStarted),
/// so the install code runs once for the run.
#[test]
fn install_code_that_leaves_a_record_in_a_single_instance_runs_once_per_run() {
    let keeper = "codeunit 60509 \"Io Keeper\" { SingleInstance = true; var R: Record \"Io Row\";
        procedure Keep() begin R.Code := 'KEEP'; end; }";
    let src = app(
        "D: Codeunit \"Io Seeder\"; K: Codeunit \"Io Keeper\";",
        "D.Seed(); K.Keep();",
        "",
        "StrSubstNo('rows=%1', S.Count())",
    );
    let rt = run_with(&format!("{src}\n{SEEDER}\n{keeper}"), "", &RunOptions::default());
    let got = failures(&rt);
    let want = "rows=1".to_string();
    assert_eq!(got, vec![(60510, want.clone()), (60511, want)], "{got:?}");
    assert_eq!(rt.phases.install_runs, 1, "{got:?}");
    assert_eq!(install_line(&rt), None, "the install code ran once");
}

/// The neighbor of issue 9227: install code that leaves a RecordRef in a Variant keeps running in each codeunit's session.
#[test]
fn install_code_that_puts_a_recordref_in_a_variant_runs_per_codeunit() {
    let src = app(
        "RR: RecordRef; V: Variant;",
        "RR.Open(Database::\"Io Row\"); V := RR;",
        "",
        "StrSubstNo('rows=%1', S.Count())",
    );
    keeps_install_per_codeunit(&src, "", "rows=0", "variant_refs");
}

/// An automatic subscriber (60504) and a manual one (60506) of the row's OnAfterInsertEvent, and what a test reads of them:
/// the Event Subscription row's "Number of Calls" (al-vm platform `with_event_stats`).
const SUBSCRIBERS: &str = "codeunit 60504 \"Io Sub\" {
        [EventSubscriber(ObjectType::Table, Database::\"Io Row\", 'OnAfterInsertEvent', '', false, false)]
        local procedure OnIns(var Rec: Record \"Io Row\"; RunTrigger: Boolean) begin end; }
    codeunit 60506 \"Io Manual\" { EventSubscriberInstance = Manual;
        [EventSubscriber(ObjectType::Table, Database::\"Io Row\", 'OnAfterInsertEvent', '', false, false)]
        local procedure OnIns(var Rec: Record \"Io Row\"; RunTrigger: Boolean) begin end; }
    codeunit 60505 \"Io Calls\" {
        procedure Of(Id: Integer): BigInteger var E: Record \"Event Subscription\";
        begin E.SetRange(\"Subscriber Codeunit ID\", Id); E.FindFirst(); exit(E.\"Number of Calls\"); end; }";

/// [`app`] with [`SUBSCRIBERS`]: the tests fail with the "Number of Calls" of both subscribers.
fn subscribed_app(locals: &str, install: &str) -> String {
    let src = app(locals, install, "", "'x'").replace(
        "begin Error('x'); end; }",
        "begin Error('auto=%1 manual=%2', C.Of(60504), C.Of(60506)); end; }",
    );
    format!(
        "{}\n{SUBSCRIBERS}",
        src.replace("Ok: Boolean;", "Ok: Boolean; C: Codeunit \"Io Calls\";")
    )
}

/// Install code that fires an automatic subscriber runs once for the run: each codeunit's session starts with the calls
/// the install code's session counted, as when it ran there.
#[test]
fn install_code_that_fires_an_automatic_subscriber_runs_once_per_run() {
    let src = subscribed_app("", "S.Code := 'SUB'; S.Insert(true);");
    let rt = run_with_system(&src);
    let got = failures(&rt);
    let want = "auto=1 manual=0".to_string();
    assert_eq!(got, vec![(60510, want.clone()), (60511, want)], "{got:?}");
    assert_eq!(rt.phases.install_runs, 1, "{got:?}");
}

/// Install code that binds a manual subscriber, fires it and unbinds it again runs once for the run: the binding ended
/// with the install code, and the calls it counted are carried.
#[test]
fn install_code_that_binds_and_unbinds_a_manual_subscriber_runs_once_per_run() {
    let src = subscribed_app(
        "M: Codeunit \"Io Manual\";",
        "BindSubscription(M); S.Code := 'MAN'; S.Insert(true); UnbindSubscription(M);",
    );
    let rt = run_with_system(&src);
    let got = failures(&rt);
    let want = "auto=1 manual=1".to_string();
    assert_eq!(got, vec![(60510, want.clone()), (60511, want)], "{got:?}");
    assert_eq!(rt.phases.install_runs, 1, "{got:?}");
}

/// The neighbor: install code whose manual subscriber stays bound (a SingleInstance codeunit holds it) keeps running in
/// each codeunit's session, once per codeunit.
#[test]
fn install_code_that_leaves_a_manual_subscriber_bound_runs_per_codeunit() {
    let holder = "codeunit 60507 \"Io Holder\" { SingleInstance = true; var M: Codeunit \"Io Manual\";
        procedure Bind() begin BindSubscription(M); end; }";
    let src = subscribed_app(
        "H: Codeunit \"Io Holder\";",
        "H.Bind(); S.Code := 'MAN'; S.Insert(true);",
    );
    let rt = run_with_system(&format!("{src}\n{holder}"));
    let got = failures(&rt);
    let want = "auto=1 manual=1".to_string();
    assert_eq!(got, vec![(60510, want.clone()), (60511, want)], "{got:?}");
    assert_eq!(rt.phases.install_runs, 2, "{got:?}");
    assert_eq!(
        install_line(&rt).as_deref(),
        Some(
            "install code: ran 2 times for the test codeunits; first reason noted that its run cannot be shared: it left `events.bindings` not as a new session holds it"
        ),
        "{got:?}"
    );
}

/// Install code that writes rows, takes a NumberSequence number and an AutoIncrement value.
const ROWS_ONLY: &str = "table 60520 \"Io Seq\" { fields { field(1; No; Integer) { AutoIncrement = true; } field(2; Code; Code[20]) { } } keys { key(PK; No) { } } }
    table 60521 \"Io Seeded\" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } } }
    codeunit 60522 \"Io Rows Installer\" { Subtype = Install;
        trigger OnInstallAppPerCompany() var S: Record \"Io Seeded\"; Q: Record \"Io Seq\"; N: BigInteger;
        begin S.Code := 'A'; S.Insert(); S.Code := 'B'; S.Insert(); Q.Code := 'I'; Q.Insert();
            NumberSequence.Insert('IOSEQ'); N := NumberSequence.Next('IOSEQ'); end; }";

/// `n` test codeunits that read what [`ROWS_ONLY`] left: the rows, the next AutoIncrement value and the next number.
fn rows_readers(n: u32) -> String {
    (0..n)
        .map(|i| {
            let id = 60530 + i;
            format!(
                "codeunit {id} \"Io Reader {id}\" {{ Subtype = Test;
                    [Test] procedure Reads() var S: Record \"Io Seeded\"; Q: Record \"Io Seq\"; I: Integer;
                    begin for I := 1 to 20000 do; Q.Code := 'T'; Q.Insert();
                        Error('rows=%1 auto=%2 next=%3', S.Count(), Q.No, NumberSequence.Next('IOSEQ')); end; }}\n"
            )
        })
        .collect()
}

/// What each of `n` readers sees; `carried`: the number sequence carries from one codeunit to the next (`--strict-order`).
fn rows_only_wants(rt: &CorpusRuntime, n: u32, carried: bool) {
    let got = failures(rt);
    let want: Vec<(u32, String)> = (0..n)
        .map(|i| {
            let next = if carried { i + 1 } else { 1 };
            (60530 + i, format!("rows=2 auto=2 next={next}"))
        })
        .collect();
    assert_eq!(got, want, "{got:?}");
}

/// The neighbor of every case above: install code that writes only rows, an AutoIncrement value and a number runs once
/// for the run, and each codeunit's session starts from what it left, as when it ran in that session.
#[test]
fn install_code_that_writes_only_rows_runs_once_per_run() {
    let src = format!("{ROWS_ONLY}\n{}", rows_readers(2));
    let rt = run_with(&src, "", &RunOptions::default());
    rows_only_wants(&rt, 2, false);
    assert_eq!(rt.phases.install_runs, 1);
    assert_eq!(install_line(&rt), None, "the install code ran once");
}

/// A budget with room for many test threads.
fn roomy() -> Option<MemoryBudget> {
    Some(MemoryBudget {
        limit: 64 << 30,
        source: "--max-memory".into(),
        rss: Arc::new(|| Some(1 << 20)),
        hard: false,
    })
}

/// Codeunits on several test threads: every thread starts each codeunit from the one install run of the run.
#[test]
fn install_code_runs_once_for_all_test_threads() {
    let src = format!("{ROWS_ONLY}\n{}", rows_readers(8));
    let rt = run_with(
        &src,
        "",
        &RunOptions {
            memory: roomy(),
            ..Default::default()
        },
    );
    rows_only_wants(&rt, 8, false);
    assert!(rt.phases.memory.most >= 2, "{:?}", rt.phases.memory);
    assert_eq!(rt.phases.install_runs, 1);
}

/// `--strict-order`: the codeunits run one after the other, the number sequence carries from one to the next (as when the
/// install code ran in each codeunit's session), and the install code runs once.
#[test]
fn install_code_runs_once_under_strict_order() {
    let src = format!("{ROWS_ONLY}\n{}", rows_readers(3));
    let rt = run_with(
        &src,
        "",
        &RunOptions {
            strict_order: true,
            ..Default::default()
        },
    );
    rows_only_wants(&rt, 3, true);
    assert_eq!(rt.phases.install_runs, 1);
}

/// A test runner's TestIsolation = Disabled: each later codeunit starts from what the codeunit before it left (a carried
/// baseline), which holds what the install code left once.
#[test]
fn a_codeunit_that_starts_from_a_carried_baseline_sees_the_install_rows_once() {
    let readers: String = (0..3)
        .map(|i| {
            let id = 60530 + i;
            let end = if i == 2 {
                "Error('rows=%1 auto=%2', S.Count(), Q.No);"
            } else {
                ""
            };
            format!(
                "codeunit {id} \"Io Reader {id}\" {{ Subtype = Test;
                    [Test] procedure Reads() var S: Record \"Io Seeded\"; Q: Record \"Io Seq\";
                    begin Q.Code := 'T'; Q.Insert(); {end} end; }}\n"
            )
        })
        .collect();
    let rt = run_with(
        &format!("{ROWS_ONLY}\n{readers}"),
        "",
        &RunOptions {
            isolation: Some(al_testrun::isolation::TestIsolation::Disabled),
            ..Default::default()
        },
    );
    let got: Vec<(u32, String)> = rt
        .results()
        .iter()
        .map(|r| (r.codeunit, format!("{:?}", r.outcome)))
        .collect();
    assert_eq!(
        got,
        vec![
            (60530, "Pass".to_string()),
            (60531, "Pass".to_string()),
            (60532, "Fail(\"rows=2 auto=4\")".to_string())
        ],
        "{got:?}"
    );
    assert_eq!(rt.phases.install_runs, 1, "{got:?}");
}
