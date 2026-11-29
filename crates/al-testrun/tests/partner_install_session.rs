//! The install session of a partner dependency app raises the Company Triggers before its per-company install code, as the
//! install session of an app under test does (al-testrun `baseline_roots.rs` `RootRun::run_app`; record/BfInstallTests.al:125-140,
//! install-upgrade/G1sInstallSessionTests.al:99). A Microsoft dependency app keeps the plain run of its install code. When
//! the Company Triggers cannot run there, they are rolled back and the install code runs without them, as before.

use al_testrun::runtime::{CorpusRuntime, Manifest};
use al_testrun::{CaseId, Outcome};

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
    let sources = (apps.iter())
        .map(|(id, deps, _, src)| al_sema::workspace::AppSource {
            id: (*id).into(),
            name: format!("app {}", &id[..2]),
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
    let rt = CorpusRuntime::run_for_apps(
        sources,
        kinds,
        &manifests,
        &Default::default(),
        None,
        Default::default(),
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
    let dep = dependency("S.SetHolder(H); H.SetSub(S); BindSubscription(S); GlobalLanguage(-5);")
        .replacen(
            "        Log: Record Log;\n    begin\n        if Session",
            "        Log: Record Log;\n        S: Codeunit ManualSub;\n        H: Codeunit Holder;\n    begin\n        if Session",
            1,
        )
        .replacen(
            "        Log: Record Log;\n    begin",
            "        Log: Record Log;\n        P: Codeunit Pinger;\n    begin\n        P.Ping();",
            1,
        )
        + BINDING_OBJECTS;
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (DEP_ID, &[], "Partner Co", dep),
    ]);
    assert!(matches!(got, Outcome::NotRun(_)), "{got:?}");
}

// Review of PR 9620, round 3: the stopped subscriber called a builtin that touches everything by the footprint's rules
// (al-vm `install_footprint.rs`; `Hyperlink` is outside its kept methods). What such a call leaves has readers no one
// site sees, so the stop is refused as a whole, as outside a partner app's install session: the test that reads the rows
// is not run (red: the install code ran as on main).
#[test]
fn a_stop_after_a_builtin_that_touches_everything_is_refused() {
    let got = outcome_of(&[
        (MAIN_ID, &[DEP_ID], "Main Co", MAIN.into()),
        (
            DEP_ID,
            &[],
            "Partner Co",
            dependency("Hyperlink('https://example.com'); GlobalLanguage(-5);"),
        ),
    ]);
    assert!(matches!(got, Outcome::NotRun(_)), "{got:?}");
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
