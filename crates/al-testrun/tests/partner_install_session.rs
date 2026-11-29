//! The install session of a partner dependency app raises the Company Triggers before its per-company install code, as the
//! install session of an app under test does (al-testrun `baseline_roots.rs` `RootRun::run_app`; record/BfInstallTests.al:125-140,
//! install-upgrade/G1sInstallSessionTests.al:99). A Microsoft dependency app keeps the plain run of its install code. When
//! the Company Triggers cannot run there, they are rolled back and the install code runs without them, as before.

use al_testrun::runtime::{CorpusRuntime, Manifest};
use al_testrun::{CaseId, Outcome};

const DEP_ID: &str = "d0000000-0000-0000-0000-000000009470";
const MAIN_ID: &str = "e0000000-0000-0000-0000-000000009470";

/// A dependency app: a log, a per-company install trigger and an OnCompanyOpen subscriber. `stop`: the subscriber fails
/// while the install trigger has not run yet.
fn dependency(stop: bool) -> String {
    let fail = if stop {
        "Log.SetRange(Kind, 'install'); if Log.IsEmpty() then Error('stops'); Log.Reset();"
    } else {
        ""
    };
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
fn rows(publisher: &str, stop: bool) -> String {
    let app = |id: &str, deps: &[&str], src: String| al_sema::workspace::AppSource {
        id: id.into(),
        name: format!("app {}", &id[..1]),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{}.al", &id[..1]), src)],
    };
    let apps = vec![app(MAIN_ID, &[DEP_ID], MAIN.into()), app(DEP_ID, &[], dependency(stop))];
    let kinds = vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency];
    let manifest = |p: &str| Manifest {
        publisher: p.into(),
        version: "1.0.0.0".into(),
        ..Manifest::default()
    };
    let manifests = [manifest("Main Co"), manifest(publisher)];
    let rt = CorpusRuntime::run_for_apps(apps, kinds, &manifests, &Default::default(), None, Default::default());
    match rt.first_outcome(&CaseId {
        codeunit: 64001,
        name: "FirstRows".into(),
    }) {
        Outcome::Fail(why) => why,
        other => panic!("expected the rows as the failure, got {other:?}"),
    }
}

#[test]
fn a_partner_dependency_apps_own_company_triggers_run_before_its_install_code() {
    let got = rows("Partner Co", false);
    assert!(got.starts_with("open;install;"), "{got}");
}

#[test]
fn a_microsoft_dependency_app_keeps_the_plain_run_of_its_install_code() {
    let got = rows("Microsoft", false);
    assert!(got.starts_with("install;"), "{got}");
}

#[test]
fn company_triggers_that_stop_in_a_partner_dependency_app_are_rolled_back_and_its_install_code_runs() {
    let got = rows("Partner Co", true);
    assert!(got.starts_with("install;"), "{got}");
}
