//! The install session of a partner dependency app raises the Company Triggers before its per-company install code, as the
//! install session of an app under test does (al-testrun `baseline_roots.rs` `RootRun::run_app`; record/BfInstallTests.al:125-140,
//! install-upgrade/G1sInstallSessionTests.al:99). A Microsoft dependency app keeps the plain run of its install code. When
//! the Company Triggers cannot run there, they are rolled back and the install code runs without them, as before.

use al_testrun::runtime::{CorpusRuntime, Manifest};
use al_testrun::{CaseId, Outcome};

#[path = "support/answering_dotnet.rs"]
mod answering_dotnet;

const DEP_ID: &str = "d0000000-0000-0000-0000-000000009470";
const MAIN_ID: &str = "e0000000-0000-0000-0000-000000009470";

/// The subscriber fails while the install trigger has not run yet.
const FAILS: &str = "Log.SetRange(Kind, 'install'); if Log.IsEmpty() then Error('stops'); Log.Reset();";
/// The subscriber switches the language and the WorkDate and is stopped by the runner (a language id it refuses at run
/// time) with no set-back: the session state after it is not known (`stopped_state.rs`).
const STOPPED_WITH_UNKNOWN_STATE: &str = "GlobalLanguage(1031); WorkDate(20300105D); GlobalLanguage(-5);";

/// A dependency app: a log, a per-company install trigger (it logs the session language) and an OnCompanyOpen subscriber
/// that runs `fail` first.
fn dependency(fail: &str) -> String {
    format!(
        r#"
table 63100 Log
{{
    DataPerCompany = false;
    fields {{ field(1; Id; Integer) {{ AutoIncrement = true; }} field(2; Kind; Text[30]) {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
    procedure MarkField() begin CurrFieldNo := 2; end;
}}
codeunit 63101 DepInstall
{{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Log: Record Log;
    begin
        Log.Kind := 'install';
        Log.Insert();
        Clear(Log);
        Log.Kind := 'language ' + Format(GlobalLanguage());
        Log.Insert();
    end;
}}
codeunit 63102 DepSubs
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record Log;
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        {fail}
        Log.Kind := 'open';
        Log.Insert();
    end;
}}
"#
    )
}

const MAIN: &str = r#"
codeunit 64001 Tests
{
    Subtype = Test;

    [Test]
    procedure FirstRows()
    var
        Log: Record Log;
        Seq: Text;
    begin
        Log.SetCurrentKey(Id);
        if Log.FindSet() then
            repeat
                Seq += Log.Kind + ';';
            until Log.Next() = 0;
        Error('%1', Seq);
    end;
}
"#;

/// The log rows the dependency app's install session left (the test fails with them as its message).
fn rows(publisher: &str, fail: &str) -> String {
    log_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], publisher, dependency(fail)),
    ])
}

/// The failure message of test `FirstRows` of the first of `apps` (id, dependencies, publisher, source), the app under
/// test; the others are dependency apps.
fn log_of(apps: &[(&str, &[&str], &str, String)]) -> String {
    match outcome_of(apps) {
        Outcome::Fail(why) => why,
        other => panic!("expected the rows as the failure, got {other:?}"),
    }
}

/// The outcome of test `FirstRows` of the first of `apps`, as in [`log_of`].
fn outcome_of(apps: &[(&str, &[&str], &str, String)]) -> Outcome {
    outcome_named(apps, &[])
}

/// [`outcome_of`], with the app at position `k` of `names` named `names[k].1` (the others `app <id prefix>`).
fn outcome_named(apps: &[(&str, &[&str], &str, String)], names: &[(usize, &str)]) -> Outcome {
    outcome_with(apps, names, Default::default(), &Default::default())
}

/// [`outcome_named`] with the .NET host `dotnet` and the run options `opts`.
fn outcome_with(
    apps: &[(&str, &[&str], &str, String)],
    names: &[(usize, &str)],
    dotnet: al_vm::dotnet::DotNetConfig,
    opts: &al_testrun::runtime::RunOptions,
) -> Outcome {
    let sources = (apps.iter().enumerate())
        .map(|(k, (id, deps, _, src))| al_sema::workspace::AppSource {
            id: (*id).into(),
            name: (names.iter().find(|(n, _)| *n == k))
                .map_or_else(|| format!("app {}", &id[..2]), |(_, name)| name.to_string()),
            dependencies: deps.iter().map(|d| d.to_string()).collect(),
            files: vec![(format!("{}.al", &id[..2]), src.clone())],
        })
        .collect();
    let kinds = (0..apps.len())
        .map(|k| {
            if k == 0 {
                al_sema::AppKind::Workspace
            } else {
                al_sema::AppKind::Dependency
            }
        })
        .collect();
    let manifests: Vec<Manifest> = (apps.iter())
        .map(|(_, _, p, _)| Manifest {
            publisher: (*p).into(),
            version: "1.0.0.0".into(),
            ..Manifest::default()
        })
        .collect();
    let rt = CorpusRuntime::run_suites_with(
        sources,
        kinds,
        &manifests,
        &Default::default(),
        None,
        dotnet,
        &[al_testrun::runtime::SuiteRun::everything()],
        opts,
    );
    rt.first_outcome(&CaseId {
        codeunit: 64001,
        name: "FirstRows".into(),
    })
}

#[test]
fn a_partner_dependency_apps_own_company_triggers_run_before_its_install_code() {
    let got = rows("Partner Co", "");
    assert!(got.starts_with("open;install;"), "{got}");
}

#[test]
fn a_microsoft_dependency_app_keeps_the_plain_run_of_its_install_code() {
    let got = rows("Microsoft", "");
    assert!(got.starts_with("install;"), "{got}");
}

#[test]
fn company_triggers_that_stop_in_a_partner_dependency_app_are_rolled_back_and_its_install_code_runs() {
    let got = rows("Partner Co", FAILS);
    assert!(got.starts_with("install;language 1033;"), "{got}");
}

// Review of PR 9620, round 1, H5: the session state after the stopped subscriber is not known, and the install code still
// runs as on main, in the language from before the Company Triggers.
#[test]
fn company_triggers_stopped_with_unknown_state_in_a_partner_dependency_app_keep_mains_install_run() {
    let got = rows("Partner Co", STOPPED_WITH_UNKNOWN_STATE);
    assert!(got.starts_with("install;language 1033;"), "{got}");
}

const P1_ID: &str = "a1000000-0000-0000-0000-000000009470";
const P2_ID: &str = "a2000000-0000-0000-0000-000000009470";

/// Partner app P1: the log, a SingleInstance counter and per-company install code that counts once.
const P1: &str = r#"
table 63100 Log
{
    DataPerCompany = false;
    fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Kind; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 63103 Counter
{
    SingleInstance = true;
    var
        N: Integer;
    procedure Next(): Integer
    begin
        N += 1;
        exit(N);
    end;
}
codeunit 63104 P1Install
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Log: Record Log;
        Counter: Codeunit Counter;
    begin
        Log.Kind := 'p1 ' + Format(Counter.Next());
        Log.Insert();
    end;
}
"#;

/// Partner app P2, on P1: its own OnCompanyOpen subscriber and its per-company install code count on P1's counter.
const P2: &str = r#"
codeunit 63105 P2Subs
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record Log;
        Counter: Codeunit Counter;
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Log.Kind := 'p2 subscriber ' + Format(Counter.Next());
        Log.Insert();
    end;
}
codeunit 63106 P2Install
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Log: Record Log;
        Counter: Codeunit Counter;
    begin
        Log.Kind := 'p2 install ' + Format(Counter.Next());
        Log.Insert();
    end;
}
"#;

// Review of PR 9620, round 1, H4: each app's install is a session of its own, and a SingleInstance codeunit starts from
// its initial state there (record/BfInstallTests.al:21-22, :125 `fixture counter=0`). P2's subscriber and install code
// share that session: the subscriber counts 1, the install code 2.
#[test]
fn a_partner_dependency_apps_install_session_starts_with_fresh_single_instance_state() {
    let got = log_of(&[
        (MAIN_ID, &[P2_ID], "Main Co", MAIN.into()),
        (P1_ID, &[], "Partner Co", P1.into()),
        (P2_ID, &[P1_ID], "Partner Co", P2.into()),
    ]);
    assert!(got.starts_with("p1 1;p2 subscriber 1;p2 install 2;"), "{got}");
}

// Review of PR 9620, round 2, H2: a row the stopped subscriber committed is set back too, with the AutoIncrement number
// it took: the install code runs on main's data, where the subscriber never ran (its first row gets number 1).
#[test]
fn a_row_committed_before_the_stop_in_a_partner_dependency_app_keeps_mains_answer() {
    let dep = dependency("Log.Kind := 'committed'; Log.Insert(); Commit(); GlobalLanguage(-5);")
        .replacen(
            "        Log: Record Log;\n    begin",
            "        Log: Record Log;\n        LastId: Integer;\n    begin",
            1,
        )
        .replace("Clear(Log);", "LastId := Log.Id; Clear(Log);")
        .replace(
            "'language ' + Format(GlobalLanguage())",
            "'language ' + Format(GlobalLanguage()) + ' id ' + Format(LastId)",
        );
    let got = log_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    assert!(got.starts_with("install;language 1033 id 1;"), "{got}");
    assert!(!got.contains("committed"), "{got}");
}

// Review of PR 9620, round 2, H2: an isolated storage key the stopped subscriber set and committed is set back too: the
// install code does not see it, as on main. Without the stop it sees the key.
#[test]
fn isolated_storage_set_before_the_stop_in_a_partner_dependency_app_keeps_mains_answer() {
    let key_log = |fail: &str| {
        let dep = dependency(fail).replace(
            "'language ' + Format(GlobalLanguage())",
            "'language ' + Format(GlobalLanguage()) + ' key ' + Format(IsolatedStorage.Contains('k'))",
        );
        log_of(&[
            (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
            (DEP_ID, &[], "Partner Co", dep),
        ])
    };
    let ran = key_log("IsolatedStorage.Set('k', 'v'); Commit();");
    assert!(ran.contains("language 1033 key Yes;"), "{ran}");
    let got = key_log("IsolatedStorage.Set('k', 'v'); Commit(); GlobalLanguage(-5);");
    assert!(got.starts_with("install;language 1033 key No;"), "{got}");
}

/// The dependency app of [`dependency`] whose install trigger logs `install_text` (an AL Text expression) first.
fn dependency_logging(fail: &str, install_text: &str) -> String {
    dependency(fail).replacen("Log.Kind := 'install';", &format!("Log.Kind := {install_text};"), 1)
}

// Review of PR 9620, round 3 (owner decision, run-time option): the stopped subscriber moved the Random sequence, which
// the runner does not set back. The install code that runs after it in the same install session reads Random: it is
// refused, and so is the test that reads the rows it wrote (red: the install code ran on the moved sequence).
#[test]
fn install_code_that_reads_random_after_a_stopped_subscriber_moved_it_is_refused() {
    let dep = dependency_logging(
        "Randomize(7); if Random(100) > 0 then; GlobalLanguage(-5);",
        "'install ' + Format(Random(1000))",
    );
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    assert!(matches!(got, Outcome::NotRun(_)), "{got:?}");
}

// Same stop, install code that does not read Random: it runs, main's answer (the rows of the install code only).
#[test]
fn install_code_that_does_not_read_random_after_a_stopped_subscriber_moved_it_runs() {
    let got = rows(
        "Partner Co",
        "Randomize(7); if Random(100) > 0 then; GlobalLanguage(-5);",
    );
    assert!(got.starts_with("install;language 1033;"), "{got}");
}

/// A manual subscriber of `Pinger.OnPing` that logs `caught`, the codeunit that holds it (a reference cycle keeps both
/// alive once the code that made them ended) and the publisher.
const BINDING_OBJECTS: &str = r#"
codeunit 63107 ManualSub
{
    EventSubscriberInstance = Manual;
    var
        H: Codeunit Holder;
    procedure SetHolder(NewH: Codeunit Holder)
    begin
        H := NewH;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::Pinger, 'OnPing', '', false, false)]
    local procedure OnPing()
    var
        Log: Record Log;
    begin
        Log.Kind := 'caught';
        Log.Insert();
    end;
}
codeunit 63108 Holder
{
    var
        S: Codeunit ManualSub;
    procedure SetSub(NewS: Codeunit ManualSub)
    begin
        S := NewS;
    end;
}
codeunit 63109 Pinger
{
    [IntegrationEvent(false, false)]
    procedure OnPing()
    begin
    end;
    procedure Ping()
    begin
        OnPing();
    end;
}
"#;

// Review of PR 9620, round 3: a binding the stopped subscriber made outlives it (its instance is held by a cycle), and the
// install code raises the event the binding catches: refused (red: the bound subscriber ran and logged `caught`).
#[test]
fn an_event_a_binding_left_by_a_stopped_subscriber_would_catch_is_refused() {
    let dep = dependency_with_var(
        "S: Codeunit ManualSub;\n        H: Codeunit Holder;",
        "S.SetHolder(H); H.SetSub(S); BindSubscription(S); GlobalLanguage(-5);",
    )
    .replacen(
        "        Log: Record Log;\n    begin",
        "        Log: Record Log;\n        P: Codeunit Pinger;\n    begin\n        P.Ping();",
        1,
    ) + BINDING_OBJECTS;
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    assert!(matches!(got, Outcome::NotRun(_)), "{got:?}");
}

/// The `dotnet` declaration of `NavUserAccountHelper`, which System Application's login chain asks before a later
/// subscriber fails (al-vm `dotnet/server_classes.rs`).
const USER_ACCOUNT_HELPER: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") { Culture = 'neutral'; PublicKeyToken = '31bf3856ad364e35';
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { } } }
"#;

/// The dependency app whose subscriber declares `var` and runs `fail`.
fn dependency_with_var(var: &str, fail: &str) -> String {
    dependency(fail).replacen(
        "        Log: Record Log;\n    begin\n        if Session",
        &format!("        Log: Record Log;\n        {var}\n    begin\n        if Session"),
        1,
    )
}

/// The rows of the dependency app whose subscriber declares `var` and runs `fail`.
fn rows_with_var(var: &str, fail: &str, extra: &str) -> Outcome {
    let dep = dependency_with_var(var, fail);
    outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", format!("{extra}{dep}")),
    ])
}

// Review of PR 9620, round 3 (owner decision 2026-11-29: a mark records state the runner's code changed, never state a
// call reached): the stopped subscriber called a builtin whose implementation writes no session state (`Hyperlink`), so
// the install code runs after the stop as on main (red: the stop was refused as a whole for reaching it).
#[test]
fn a_stop_after_a_builtin_that_writes_no_session_state_keeps_mains_install_run() {
    let got = rows("Partner Co", "Hyperlink('https://example.com'); GlobalLanguage(-5);");
    assert!(got.starts_with("install;language 1033;"), "{got}");
}

// Same decision, the shape of System Application's login chain (r3e: every partner dependency with System Application
// lost its install run): a .NET member that only answers a Boolean leaves nothing (red: refused for reaching .NET).
#[test]
fn a_stop_after_a_dotnet_member_that_only_reads_keeps_mains_install_run() {
    let got = rows_with_var(
        "H: DotNet NavUserAccountHelper;",
        "if H.IsUserDelegatedAdmin() then; GlobalLanguage(-5);",
        USER_ACCOUNT_HELPER,
    );
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Same decision: the stopped subscriber created a task and committed it, so the session holds a task main never made
// (al-vm `session_fields.rs` `tasks`, `tasks.rs`). Who reads it is not one site: the stop is refused as a whole (red: the
// install code ran as on main).
#[test]
fn a_stop_that_left_a_committed_task_is_refused() {
    let got = rows_with_var(
        "T: Guid;",
        "T := TaskScheduler.CreateTask(Codeunit::DepInstall, 0, true); Commit(); GlobalLanguage(-5);",
        "",
    );
    assert!(matches!(got, Outcome::NotRun(_)), "{got:?}");
}

// Same stop, the task created and not committed: the stop's rollback removes it (tasks.rs, PlTTaskScheduler.al:198-215),
// so nothing is left and the install code runs as on main.
#[test]
fn a_stop_whose_task_its_rollback_removed_keeps_mains_install_run() {
    let got = rows_with_var(
        "T: Guid;",
        "T := TaskScheduler.CreateTask(Codeunit::DepInstall, 0, true); GlobalLanguage(-5);",
        "",
    );
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Same stop as the Random case, install code that calls `Randomize(seed)` before it draws: the sequence is the seed's
// (types/TestRandomSeededContracts.al:111-131), so the draw runs, main's answer.
#[test]
fn install_code_that_reseeds_random_after_a_stopped_subscriber_moved_it_runs() {
    let dep = dependency("Randomize(7); if Random(100) > 0 then; GlobalLanguage(-5);").replacen(
        "        Log.Kind := 'install';",
        "        Randomize(3);\n        Log.Kind := 'install ' + Format(Random(1000));",
        1,
    );
    let got = log_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    assert!(got.starts_with("install ") && got.contains(";language 1033;"), "{got}");
}

// Review of PR 9620, round 4 (H1): the stopped subscriber caught an error, so GetLastErrorText answers it, which the
// set-back does not cover. The install code after the stop logs it: main's answer ('', the subscriber never ran) or a
// refusal (red: the install code logged 'boom').
#[test]
fn a_stop_after_a_caught_error_keeps_mains_last_error_or_is_refused() {
    let failer = "codeunit 63110 Failer { trigger OnRun() begin Error('boom'); end; }\n";
    let dep = dependency_logging(
        "if not Codeunit.Run(Codeunit::Failer) then; GlobalLanguage(-5);",
        "'install ' + GetLastErrorText()",
    ) + failer;
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    match got {
        Outcome::NotRun(_) => {}
        Outcome::Fail(rows) => assert!(rows.starts_with("install ;language 1033;"), "{rows}"),
        other => panic!("expected main's rows or a refusal, got {other:?}"),
    }
}

// Same round (H1, scenario B): the stopped subscriber set the application areas; the install code logs them.
#[test]
fn a_stop_after_application_area_keeps_mains_areas_or_is_refused() {
    let dep = dependency_logging(
        "ApplicationArea('#Suite'); GlobalLanguage(-5);",
        "'install ' + ApplicationArea()",
    );
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    match got {
        Outcome::NotRun(_) => {}
        Outcome::Fail(rows) => assert!(rows.starts_with("install ;language 1033;"), "{rows}"),
        other => panic!("expected main's rows or a refusal, got {other:?}"),
    }
}

// Same round (H2): the stopped subscriber started code coverage logging, which `CodeCoverageLog()` reads.
#[test]
fn a_stop_after_code_coverage_log_keeps_mains_answer_or_is_refused() {
    let dep = dependency_logging(
        "CodeCoverageLog(true); GlobalLanguage(-5);",
        "'install ' + Format(CodeCoverageLog())",
    );
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    match got {
        Outcome::NotRun(_) => {}
        Outcome::Fail(rows) => assert!(rows.starts_with("install No;language 1033;"), "{rows}"),
        other => panic!("expected main's rows or a refusal, got {other:?}"),
    }
}

const A_ID: &str = "a0000000-0000-0000-0000-000000009470";

/// Partner app A (installed before the dependency app, which depends on it): a table, a per-company install trigger
/// that runs `install` and an OnCompanyOpen subscriber that runs `open` in an install session.
fn earlier_app(install: &str, open: &str) -> String {
    format!(
        r#"
table 63200 ALog
{{
    fields {{ field(1; Id; Integer) {{ }} field(2; Kind; Text[30]) {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
    procedure MarkField() begin CurrFieldNo := 2; end;
}}
codeunit 63201 AInstall
{{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        ALog: Record ALog;
        T: Guid;
        RR1: RecordRef;
        RR2: RecordRef;
        F: File;
    begin
        {install}
    end;
}}
codeunit 63202 ASubs
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        {open}
    end;
}}
"#
    )
}

/// The outcome after partner app A (`earlier_app(a_install, a_open)`) and then the dependency app `dep`, which depends on A.
fn after_earlier_app((a_install, a_open): (&str, &str), dep: String) -> Outcome {
    outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (A_ID, &[], "Partner Co", earlier_app(a_install, a_open)),
        (DEP_ID, &[A_ID], "Partner Co", dep),
    ])
}

// Same round (H3): an earlier app's Company Triggers subscriber seeded the Random sequence in its own install session; the
// stopped subscriber seeds it again without a draw. The install code after the stop draws: main never seeded it, so the
// draw is refused (red: it drew from seed 7).
#[test]
fn a_stop_that_reseeded_random_after_an_earlier_seed_is_refused_on_a_draw() {
    let dep = dependency_logging("Randomize(7); GlobalLanguage(-5);", "'install ' + Format(Random(1000))");
    let got = after_earlier_app(("", "Randomize(5);"), dep);
    assert!(matches!(got, Outcome::NotRun(_)), "{got:?}");
}

// Same round (H4): an earlier app's install code left a group 1 filter that ends with its install session; the stopped
// subscriber touched nothing. The install code runs as on main (red: the stop was refused for "group 1 filters").
#[test]
fn a_stop_after_an_earlier_apps_group1_filter_keeps_mains_install_run() {
    let dep = dependency("GlobalLanguage(-5);");
    let got = after_earlier_app(("ALog.FilterGroup(1); ALog.SetRange(Kind, 'x');", ""), dep);
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Same round (L2), and review round 6 (audit item 6): an earlier app's install code left a committed task. Main has it
// too, and the stop compares the tasks by value: the stopped subscriber created none, so the install code runs as on
// main (red: refused as "tasks, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_app_left_a_task_keeps_mains_install_run() {
    let dep = dependency("GlobalLanguage(-5);");
    let got = after_earlier_app(
        (
            "T := TaskScheduler.CreateTask(Codeunit::AInstall, 0, true); Commit();",
            "",
        ),
        dep,
    );
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Review round 6 (audit item 6): an earlier app's install code made a temporary file; the count that names the next one
// is compared by value, and the stopped subscriber made none (red: refused as "temp_files, which already held state
// before they ran").
#[test]
fn a_stop_after_an_earlier_apps_temp_file_keeps_mains_install_run() {
    let dep = dependency("GlobalLanguage(-5);");
    let got = after_earlier_app(("F.CreateTempFile(); F.Close();", ""), dep);
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Same audit item: the stopped subscriber made a temporary file itself, so the next file's name is not main's: refused.
#[test]
fn a_stop_that_made_a_temp_file_is_refused() {
    let got = rows_with_var("F: File;", "F.CreateTempFile(); F.Close(); GlobalLanguage(-5);", "");
    expect_refused_for(got, "temp_files");
}

// Review of PR 9620, round 4 (H1): an earlier app's install code copied a RecordRef by assignment; its handles are gone
// with its frame, so no later read can tell it ran. The stopped subscriber touched nothing: the install code runs as on
// main (red: refused as "variant_refs, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_apps_recordref_copy_keeps_mains_install_run() {
    let dep = dependency("GlobalLanguage(-5);");
    let got = after_earlier_app(("RR1.Open(Database::ALog); RR2 := RR1;", ""), dep);
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Same finding: the stopped subscriber copies a RecordRef into a local itself, then stops; the handles are gone when its
// frame unwinds (red: refused as "variant_refs").
#[test]
fn a_stop_after_its_own_recordref_copy_keeps_mains_install_run() {
    let got = rows_with_var(
        "RR1: RecordRef;\n        RR2: RecordRef;",
        "RR1.Open(Database::Log); RR2 := RR1; GlobalLanguage(-5);",
        "",
    );
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

const SYSAPP_ID: &str = "c0000000-0000-0000-0000-000000009470";

/// An app named "System Application" whose "Temp Blob Impl." opens a stream on the Blob field of a temporary record
/// (TempBlobImpl.Codeunit.al's shape), called from its own install code: the field is noted, and the record is gone when
/// the install code ends.
const SYSAPP: &str = r#"
table 63300 "Temp Blob Rec"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; Blob; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 63301 "Temp Blob Impl."
{
    procedure Open()
    var
        TempBlob: Record "Temp Blob Rec" temporary;
        OutS: OutStream;
    begin
        TempBlob.Blob.CreateOutStream(OutS);
        OutS.WriteText('x');
    end;
}
codeunit 63302 SysInstall
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Impl: Codeunit "Temp Blob Impl.";
    begin
        Impl.Open();
    end;
}
"#;

// Same finding: System Application's install code opened a Temp Blob stream earlier in the session; the record is gone,
// so no later read can tell. The stopped subscriber touched nothing: the install code runs as on main (red: refused as
// "temp_blob_impl_fields, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_temp_blob_stream_keeps_mains_install_run() {
    let got = outcome_named(
        &[
            (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
            (SYSAPP_ID, &[], "Microsoft", SYSAPP.into()),
            (DEP_ID, &[SYSAPP_ID], "Partner Co", dependency("GlobalLanguage(-5);")),
        ],
        &[(1, "System Application")],
    );
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

/// A card page on the dependency app's log, for a subscriber's Page variable.
const LOG_CARD: &str =
    "page 63110 LogCard { SourceTable = Log; layout { area(Content) { field(Kind; Rec.Kind) { } } } }\n";

// Same finding, the other lists of weak references the stop compares (`events.pages_with_instance`): the stopped
// subscriber gave a Page variable of its own an instance; the page is gone when its frame unwinds (red: refused as
// "events.pages_with_instance").
#[test]
fn a_stop_after_a_page_variable_of_its_own_keeps_mains_install_run() {
    let got = rows_with_var("P: Page LogCard;", "P.SetRecord(Log); GlobalLanguage(-5);", LOG_CARD);
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

/// [`LOG_CARD`] with a part, and a procedure that reaches it.
const LOG_CARD_WITH_PART: &str = "page 63111 LogLines { PageType = ListPart; SourceTable = Log; layout { area(Content) { repeater(R) { field(Kind; Rec.Kind) { } } } }\n\
    procedure Reach()\n    begin\n    end;\n}\n\
    page 63110 LogCard { SourceTable = Log; layout { area(Content) { part(Sub; LogLines) { } } }\n\
    procedure Reach()\n    begin\n        CurrPage.Sub.Page.Reach();\n    end;\n}\n";

// Runner PR 12119: the part of a page that is gone is gone with it (red on main: refused as
// "events.pages_with_instance", the part counted because its host's part list holds it).
#[test]
fn a_stop_after_a_page_variable_that_reached_its_part_keeps_mains_install_run() {
    let got = rows_with_var("P: Page LogCard;", "P.Reach(); GlobalLanguage(-5);", LOG_CARD_WITH_PART);
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Review of PR 9620, round 5 (H1): the `refuse` class the stop compares counts the live entries of its lists of weak
// references too. The stopped subscriber set CurrFieldNo on a local record (`CurrFieldNo :=` in a table procedure, the one
// assignment AL compiles); the record is gone when its frame unwinds
// (red: refused as "pages").
#[test]
fn a_stop_after_curr_field_no_on_a_local_record_keeps_mains_install_run() {
    let got = rows_with_var("L: Record Log;", "L.MarkField(); GlobalLanguage(-5);", "");
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Same finding: an earlier app's install code set CurrFieldNo on a local record; the stopped subscriber touched nothing
// (red: refused as "pages, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_apps_curr_field_no_keeps_mains_install_run() {
    let dep = dependency("GlobalLanguage(-5);");
    let got = after_earlier_app(("ALog.MarkField();", ""), dep);
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

/// A processing-only report on the dependency app's log, for a subscriber's Report variable.
const LOG_REPORT: &str = "report 63120 LogReport { ProcessingOnly = true; dataset { dataitem(L; Log) { } } }\n";

// Same finding: the stopped subscriber called SetTableView on a local report with a local record; both are gone when its
// frame unwinds (red: refused as "report").
#[test]
fn a_stop_after_set_table_view_on_a_local_report_keeps_mains_install_run() {
    let got = rows_with_var(
        "R: Report LogReport;",
        "R.SetTableView(Log); GlobalLanguage(-5);",
        LOG_REPORT,
    );
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Same finding, a list of report instances (`variable_culture`): the stopped subscriber set the language of a local report
// (red: refused as "report").
#[test]
fn a_stop_after_the_language_of_a_local_report_keeps_mains_install_run() {
    let got = rows_with_var(
        "R: Report LogReport;",
        "R.Language(1031); GlobalLanguage(-5);",
        LOG_REPORT,
    );
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

/// A `StringBuilder` declaration for app code; `Append` and the constructor are served in process (al-host `inproc.txt`),
/// `Insert` is not.
const STRING_BUILDER: &str = r#"dotnet { assembly("mscorlib") { type("System.Text.StringBuilder"; "Builder") { } } }
"#;

/// The outcome after `apps`, run on [`answering_dotnet::with_stand_ins`].
fn on_dotnet(apps: &[(&str, &[&str], &str, String)]) -> Outcome {
    let dotnet = al_vm::dotnet::DotNetConfig {
        host: answering_dotnet::with_stand_ins(),
        ..Default::default()
    };
    outcome_with(apps, &[], dotnet, &Default::default())
}

/// The dependency app whose subscriber declares a StringBuilder `B` and runs `fail`.
fn dependency_with_builder(fail: &str) -> String {
    let dep = dependency_with_var("B: DotNet Builder;", fail);
    format!("{STRING_BUILDER}{dep}")
}

fn expect_main_rows(got: Outcome) {
    match got {
        Outcome::Fail(rows) => assert!(rows.starts_with("install;language 1033;"), "{rows}"),
        other => panic!("expected main's install rows, got {other:?}"),
    }
}

// Review of PR 9620, round 6 (audit item 3): the stopped subscriber built a local StringBuilder through members served in
// process, which touch no lasting resource (al-vm `dotnet/mod.rs` `member_kept_at_stop`); its handle goes with the
// frame. The install code runs as on main (red: refused as "dotnet", the host session it opened).
#[test]
fn a_stop_after_a_local_string_builder_keeps_mains_install_run() {
    let got = on_dotnet(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (
            DEP_ID,
            &[],
            "Partner Co",
            dependency_with_builder("B := B.StringBuilder(); B.Append('x'); GlobalLanguage(-5);"),
        ),
    ]);
    expect_main_rows(got);
}

// Same audit item: the stopped subscriber made a host call the stand-ins do not serve; what it did to the host, its
// statics included, is not seen: refused.
#[test]
fn a_stop_that_made_a_host_dotnet_call_is_refused() {
    let got = on_dotnet(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (
            DEP_ID,
            &[],
            "Partner Co",
            dependency_with_builder("B := B.StringBuilder(); B.Insert(0, 'x'); GlobalLanguage(-5);"),
        ),
    ]);
    expect_refused_for(got, "dotnet");
}

// Review of PR 9812, round 1 (MED 1): the stopped subscriber made `MailAddress` calls (ADR-079 amendment 2 listed them for the
// install footprint, deleted by ADR-082). Their stop stays main's: a host call the stop does not see into, refused (red: the install
// code ran as on main).
#[test]
fn a_stop_after_mail_address_calls_is_refused() {
    let decl = r#"dotnet { assembly("System") { type("System.Net.Mail.MailAddress"; "MailAddr") { } } }
"#;
    let dep = dependency_with_var(
        "M: DotNet MailAddr; T: Text;",
        "M := M.MailAddress('john.doe@example.com'); T := M.ToString(); GlobalLanguage(-5);",
    );
    let got = on_dotnet(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", format!("{decl}{dep}")),
    ]);
    expect_refused_for(got, "dotnet");
}

// Same audit item, the earlier-app shape: an earlier app's install code made a host call; the stopped subscriber made none,
// so the host state is the one main has too (red: refused as "dotnet, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_apps_host_dotnet_call_keeps_mains_install_run() {
    let a = earlier_app("", "").replacen(
        "        F: File;\n    begin\n",
        "        F: File;\n        B: DotNet Builder;\n    begin\n        B := B.StringBuilder(); B.Insert(0, 'x');\n",
        1,
    );
    let got = on_dotnet(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (A_ID, &[], "Partner Co", format!("{STRING_BUILDER}{a}")),
        (DEP_ID, &[A_ID], "Partner Co", dependency("GlobalLanguage(-5);")),
    ]);
    expect_main_rows(got);
}

// Review round 6 (audit item 4): the stopped subscriber wrote a Query as CSV into the Blob of a local temporary record;
// the record is gone with its frame, so the session's handle on that Blob is the only one left (al-vm
// `install_left/clients.rs` `report_as_new`). The install code runs as on main (red: refused as "report").
#[test]
fn a_stop_after_a_query_csv_into_a_local_blob_keeps_mains_install_run() {
    let extra = r#"
table 63150 BlobT
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; B; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
query 63151 LogQ
{
    elements { dataitem(L; Log) { column(Kind; Kind) { } } }
}
"#;
    let got = rows_with_var(
        "TB: Record BlobT; OS: OutStream;",
        "TB.B.CreateOutStream(OS); Query.SaveAsCsv(Query::LogQ, OS); GlobalLanguage(-5);",
        extra,
    );
    expect_main_rows(got);
}

// Review round 6 (audit item 5): an earlier app's install code caught a deferred duplicate-key error (Codeunit.Run), which
// moved the count read only as a difference around one TestPage action. The stopped subscriber changed nothing: the
// install code runs as on main (red: refused as "tx.deferred_raised, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_apps_caught_deferred_duplicate_keeps_mains_install_run() {
    let a = format!(
        "{}{}",
        earlier_app("Commit(); if not Codeunit.Run(Codeunit::ADup) then;", ""),
        r#"
codeunit 63203 ADup
{
    trigger OnRun()
    var
        ALog: Record ALog;
    begin
        ALog.Id := 1;
        ALog.Insert();
        ALog.Id := 1;
        ALog.Insert();
        ALog.FindFirst();
    end;
}
"#
    );
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (A_ID, &[], "Partner Co", a),
        (DEP_ID, &[A_ID], "Partner Co", dependency("GlobalLanguage(-5);")),
    ]);
    expect_main_rows(got);
}

// Review round 6 (audit item 2): the run's company has a resource folder, so every install session reads its files
// through al-testrun `ResourceFiles`, whose `changed` keeps the trait's answer. The stop compares the count of its writes
// (`FileSystem::change_count`): the stopped subscriber wrote nothing, so the install code runs as on main (red: refused as
// "host, which already held state before they ran").
const BASE_ID: &str = "b0000000-0000-0000-0000-000000009470";

#[test]
fn a_stop_in_a_company_with_a_resource_folder_keeps_mains_install_run() {
    const BUILD: &str = r#"
codeunit 63300 "Build Company"
{
    trigger OnRun()
    begin
    end;
}
"#;
    let dir = tempfile::tempdir().unwrap();
    let apps = [
        (MAIN_ID, &[DEP_ID, BASE_ID][..], "Main Co", MAIN.to_string()),
        (BASE_ID, &[][..], "Microsoft", BUILD.to_string()),
        (DEP_ID, &[][..], "Partner Co", dependency("GlobalLanguage(-5);")),
    ];
    let opts = al_testrun::runtime::RunOptions {
        company_data: Some(al_testrun::company_data::CompanyData {
            codeunit: 63300,
            name: "Build Company".into(),
            resources: Some(dir.path().to_path_buf()),
            identity: "resource folder".into(),
            environment: None,
            installed_first: None,
            method: None,
            more_steps: Vec::new(),
            no_client: false,
            evaluation_company: false,
        }),
        ..Default::default()
    };
    expect_main_rows(outcome_with(&apps, &[], Default::default(), &opts));
}

/// Partner app A's report objects: a processing-only report whose OnPreReport sets `CurrReport.PrintOnlyIfDetail`
/// (only a later run start clears it, al-vm reports.rs), and a report whose `DataItemTableView` holds `const(0D)` on a
/// Date field, whose run fails before OnPreReport (record/P136Report.al:331-351), run by a codeunit for a caller to catch.
const A_REPORTS: &str = r#"
report 63204 APrintDetail
{
    ProcessingOnly = true;
    dataset { dataitem(L; ALog) { } }
    trigger OnPreReport()
    begin
        CurrReport.PrintOnlyIfDetail := true;
    end;
}
table 63206 ADated
{
    fields { field(1; Id; Integer) { } field(2; D; Date) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
report 63207 AZeroView
{
    ProcessingOnly = true;
    dataset { dataitem(X; ADated) { DataItemTableView = where(D = const(0D)); } }
}
codeunit 63208 ARunZero
{
    trigger OnRun()
    begin
        Report.Run(Report::AZeroView, false);
    end;
}
"#;

/// The outcome after partner app A (its install code runs `a_install`, with [`A_REPORTS`] and `a_extra`) and the
/// dependency app `dep`.
fn after_earlier_app_with(a_install: &str, a_extra: &str, dep: String) -> Outcome {
    outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (
            A_ID,
            &[],
            "Partner Co",
            format!("{}{A_REPORTS}{a_extra}", earlier_app(a_install, "")),
        ),
        (DEP_ID, &[A_ID], "Partner Co", dep),
    ])
}

/// The refusal of the stop, which names the session field `field` that changed.
fn expect_refused_for(got: Outcome, field: &str) {
    let field = &format!("session state ({field}");
    match got {
        Outcome::NotRun(why) => assert!(why.contains(field), "{why}"),
        other => panic!("expected the refusal for {field}, got {other:?}"),
    }
}

// Review of PR 9620, round 6 (H1): an earlier app's install code ran a report whose OnPreReport set PrintOnlyIfDetail,
// which stays set until the next run start. Main has that value too, and the stop compares it by value: the stopped
// subscriber ran no report, so the install code runs as on main (red: refused as "report, which already held state
// before they ran").
#[test]
fn a_stop_after_an_earlier_apps_print_only_if_detail_keeps_mains_install_run() {
    let got = after_earlier_app_with(
        "Report.Run(Report::APrintDetail, false);",
        "",
        dependency("GlobalLanguage(-5);"),
    );
    expect_main_rows(got);
}

// Same finding: an earlier app's install code caught the failed run of a `const(0D)` view (`zero_date_view_failed`)
// (red: refused as "report, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_apps_failed_zero_date_view_keeps_mains_install_run() {
    let got = after_earlier_app_with(
        "Commit(); if not Codeunit.Run(Codeunit::ARunZero) then;",
        "",
        dependency("GlobalLanguage(-5);"),
    );
    expect_main_rows(got);
}

// Same finding (L3): the stopped subscriber ran the report itself, so the flag is not main's: refused.
#[test]
fn a_stop_that_set_print_only_if_detail_is_refused() {
    let dep = dependency("Report.Run(Report::APrintDetail, false); GlobalLanguage(-5);");
    expect_refused_for(after_earlier_app_with("", "", dep), "report");
}

// Same finding (L3): the stopped subscriber's own `const(0D)` view run failed, which stops it: refused.
#[test]
fn a_stop_by_a_failed_zero_date_view_is_refused() {
    let dep = dependency("Report.Run(Report::AZeroView, false);");
    expect_refused_for(after_earlier_app_with("", "", dep), "report");
}

/// Partner app A's `TableType = CRM` table, over the platform's test connection (session-system/
/// TestDatabaseTableConnectionCrm.al:128-170).
const A_CRM: &str = r#"
table 63205 ACrm
{
    TableType = CRM;
    ExternalName = 'a_entity';
    fields
    {
        field(1; EntityId; Guid) { ExternalName = 'a_entityid'; ExternalType = 'Uniqueidentifier'; ExternalAccess = Insert; }
        field(2; Name; Text[100]) { ExternalName = 'a_name'; ExternalType = 'String'; }
    }
    keys { key(PK; EntityId) { Clustered = true; } }
}
"#;

/// A's install code: registers the CRM test connection and makes it the default.
const A_REGISTERS_CRM: &str = "RegisterTableConnection(TableConnectionType::CRM, 'ATEST', '@@test@@'); \
     SetDefaultTableConnection(TableConnectionType::CRM, 'ATEST');";

// Review of PR 9620, round 6 (H2): an earlier app's install code registered a CRM connection and wrote nothing. The stop
// compares the CRM stores by value (change counter and flags per connection): the stopped subscriber touched no CRM table,
// so the install code runs as on main (red: refused as "crm_stores, which already held state before they ran").
#[test]
fn a_stop_after_an_earlier_apps_crm_registration_keeps_mains_install_run() {
    let got = after_earlier_app_with(A_REGISTERS_CRM, A_CRM, dependency("GlobalLanguage(-5);"));
    expect_main_rows(got);
}

// Same finding (L3): the stopped subscriber wrote a row through the earlier app's connection: refused.
#[test]
fn a_stop_that_wrote_a_crm_row_is_refused() {
    let dep = dependency_with_var("C: Record ACrm;", "C.Name := 'x'; C.Insert(); GlobalLanguage(-5);");
    expect_refused_for(after_earlier_app_with(A_REGISTERS_CRM, A_CRM, dep), "crm_stores");
}

// Review of PR 9620, round 6 (H3): the stopped subscriber bound a local manual subscriber, whose instance dies with its
// frame. The live bound instances are the same after the stop as before, so the Event Subscription table's count is put
// back to main's (al-vm `stop_left.rs`) and the install code runs as on main (red: refused as "events.event_stats.active").
#[test]
fn a_stop_after_a_local_binding_keeps_mains_install_run() {
    let dep =
        dependency_with_var("S: Codeunit ManualSub;", "BindSubscription(S); GlobalLanguage(-5);") + BINDING_OBJECTS;
    expect_main_rows(outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]));
}

/// A table whose primary key is one Date field, as record/filters/SqlDateFloor1753.al:2468 renames it.
const DATE_KEY: &str = r#"
table 63110 DateKey
{
    DataPerCompany = false;
    fields { field(1; Dk; Date) { } field(2; V; Integer) { } }
    keys { key(PK; Dk) { Clustered = true; } }
}
"#;

// Review of PR 9620, round 6 (H3): the stopped subscriber's Rename to a Date its SQL column cannot hold raised the
// platform's error (record/filters/SqlDateFloor1753.al:2468-2500), which stopped it; the renamed record died with its
// frame, so no catch can reach it (`tx.failed_sql_rename` compares what still lives). The install code runs as on main
// (red: refused as "tx.failed_sql_rename").
#[test]
fn a_stop_by_a_sql_range_rename_of_a_local_record_keeps_mains_install_run() {
    let dep = dependency_with_var(
        "D: Record DateKey;",
        "D.Dk := 20240102D; D.Insert(); D.Get(20240102D); D.Rename(17530102D);",
    ) + DATE_KEY;
    expect_main_rows(outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]));
}

// Review of PR 9620, round 6 (L3): an earlier app's install code wrote a file and closed it; the stopped subscriber opened
// it and its frame dropped the File without Close, so the count of open Files (`placeholder_files`) is not main's: refused.
#[test]
fn a_stop_that_dropped_an_open_file_is_refused() {
    let dep = dependency_with_var("F: File;", "F.Open('a.txt'); GlobalLanguage(-5);");
    let a_install = "F.TextMode(true); F.Create('a.txt'); F.Write('x'); F.Close();";
    expect_refused_for(after_earlier_app_with(a_install, "", dep), "placeholder_files");
}
