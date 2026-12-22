//! The company a run builds before its tests (`--company-data`, `company_data.rs`): the company data codeunit and the
//! steps it runs, and the tests that run after a step that did not run to its end (ADR-083 decision 2).
use super::tests::*;
use super::*;
use al_sema::workspace::AppSource;

/// [`with_baseline`] whose baseline also runs a company data codeunit (`--company-data demotool`, `company_data.rs`).
fn with_company_data(main: &str, dep: &str, company: crate::company_data::CompanyData) -> impl Fn(&str) -> Outcome {
    with_company_data_apps(main, &[("dep", &[], dep)], company)
}

/// [`with_company_data`] with several dependency apps: (name, the apps it depends on, source). The test app depends on
/// every one of them.
fn with_company_data_apps(
    main: &str,
    deps: &[(&str, &[&str], &str)],
    company: crate::company_data::CompanyData,
) -> impl Fn(&str) -> Outcome + use<> {
    let rt = company_data_runtime(main, deps, company);
    move |name: &str| {
        rt.first_outcome(&CaseId {
            codeunit: 50001,
            name: name.into(),
        })
    }
}

/// ADR-083 decision 2 (owner answer 4): when the company data was not built, every test runs after it. Gives, per test
/// of codeunit 50001, its outcome and whether it is marked `ran-after-refused-step`.
fn after_company_data(
    main: &str,
    dep: &str,
    company: crate::company_data::CompanyData,
) -> impl Fn(&str) -> (Outcome, bool) {
    let rt = company_data_runtime(main, &[("dep", &[], dep)], company);
    move |name: &str| {
        let case = CaseId {
            codeunit: 50001,
            name: name.into(),
        };
        let marked = rt
            .assumptions_in(&rt.suites[0], &case)
            .contains(&Assumption::RanAfterRefusedStep);
        (rt.first_outcome(&case), marked)
    }
}

/// The test codeunit of the company data refusals: a test that touches nothing, one that fails.
const PLAIN_AND_FAILS: &str = "codeunit 50001 \"T\" { Subtype = Test; [Test] procedure Plain() begin end; [Test] procedure Fails() begin Error('x'); end; }";

/// Whether `outcome` of `Plain` and `Fails` of [`PLAIN_AND_FAILS`] are those after the company data step that stopped for a
/// reason that holds `why`: a marked pass, and a failure with the line.
fn ran_after_company_data(outcome: &impl Fn(&str) -> (Outcome, bool), why: &str) -> bool {
    let line = format!(
        "x\nran after refused company data ({}",
        crate::company_data::BLOCKED_NOTE
    );
    outcome("Plain") == (Outcome::Pass, true)
        && matches!(outcome("Fails"), (Outcome::Fail(m), true) if m.starts_with(&line) && m.contains(why))
}

/// The run of [`with_company_data_apps`].
fn company_data_runtime(
    main: &str,
    deps: &[(&str, &[&str], &str)],
    company: crate::company_data::CompanyData,
) -> CorpusRuntime {
    let app = |id: &str, deps: &[&str], src: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    };
    let opts = RunOptions {
        company_data: Some(company),
        ..Default::default()
    };
    let names: Vec<&str> = deps.iter().map(|d| d.0).collect();
    let mut apps = vec![app("main", &names, main)];
    let mut kinds = vec![al_sema::AppKind::Workspace];
    for (name, on, src) in deps {
        apps.push(app(name, on, src));
        kinds.push(al_sema::AppKind::Dependency);
    }
    CorpusRuntime::run_suites_with(
        apps,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    )
}

fn demo_company(resources: Option<std::path::PathBuf>) -> crate::company_data::CompanyData {
    crate::company_data::CompanyData {
        codeunit: 50130,
        name: "Build Company".into(),
        resources,
        identity: "test".into(),
        environment: None,
        installed_first: None,
        method: None,
        more_steps: Vec::new(),
        no_client: false,
        evaluation_company: false,
    }
}

// Microsoft's Legacy lane (BCApps build/scripts/ImportTestDataInBcContainer.ps1:907-923): only the base apps are installed
// when the company is created and the DemoTool runs; every other app is installed after, so its install code runs after
// the company data codeunit and its subscribers do not run before that. The company is built on an on-prem server.
#[test]
fn only_the_apps_installed_first_take_part_in_building_the_company_and_the_rest_install_after_it() {
    let dep = format!(
        "{SETUP_DEP}
codeunit 50130 \"Build Company\" {{
  trigger OnRun() var L: Record \"Order Log\"; S: Record \"Setup\"; H: DotNet NavTenantSettingsHelper; begin
    L.What := 'demo'; L.Insert(); OnBuilt();
    S.Get(); S.Value := S.Value + '+sandbox:' + Format(H.IsSandbox()); S.Modify(); end;
  [IntegrationEvent(false, false)] procedure OnBuilt() begin end; }}
dotnet {{ assembly(\"Microsoft.Dynamics.Nav.Ncl\") {{ type(\"Microsoft.Dynamics.Nav.NavUserAccount.NavTenantSettingsHelper\"; \"NavTenantSettingsHelper\") {{ }} }} }}"
    );
    let late = r#"
codeunit 50140 "Late Installer" { Subtype = Install;
  trigger OnInstallAppPerCompany() var L: Record "Order Log"; begin L.What := 'late-company'; L.Insert(); end; }
codeunit 50141 "Late Subs" {
  [EventSubscriber(ObjectType::Codeunit, Codeunit::"Build Company", 'OnBuilt', '', false, false)]
  local procedure OnBuilt() var L: Record "Order Log"; begin L.What := 'late-sub'; L.Insert(); end; }
"#;
    let main = "codeunit 50001 \"T\" { Subtype = Test; var L: Codeunit \"Lib\"; \
         [Test] procedure Order() var O: Record \"Order Log\"; T: Text; begin \
           O.FindSet(); repeat T += O.What + ';'; until O.Next() = 0; \
           if T <> 'A-company;B-company;init;demo;late-company;' then Error(T); end; \
         [Test] procedure OnPrem() begin if L.ReadSetup() <> 'installed+initialized+sandbox:No' then Error(L.ReadSetup()); end; }";
    let mut company = demo_company(None);
    company.installed_first = Some(vec!["DEP".into()]);
    company.environment = Some(al_host::Environment::OnPrem);
    let outcome = with_company_data_apps(main, &[("dep", &[], &dep), ("late", &["dep"], late)], company);
    assert_eq!(outcome("Order"), Outcome::Pass);
    assert_eq!(outcome("OnPrem"), Outcome::Pass);
}

#[test]
fn a_company_data_codeunit_runs_after_company_initialize_and_every_test_starts_from_what_it_wrote() {
    // BCApps' CI for the Legacy lane: Company-Initialize, then the DemoTool's action (`Invoke-LegacyDemoDataTool`). The
    // codeunit reads its resource file through `File`, by a relative path, matched without case.
    let dir = std::env::temp_dir().join(format!("alr-company-data-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("Config.XML"), b"from-file").unwrap();
    let dep = format!(
        "{SETUP_DEP}
codeunit 50130 \"Build Company\" {{
  trigger OnRun() var S: Record \"Setup\"; L: Record \"Order Log\"; F: File; I: InStream; T: Text; begin
    F.Open('config.xml'); F.CreateInStream(I); I.ReadText(T); F.Close();
    S.Get(); S.Value := S.Value + '+' + T; S.Modify();
    L.What := 'demo'; L.Insert(); end; }}"
    );
    let outcome = with_company_data(
        "codeunit 50001 \"T\" { Subtype = Test; var L: Codeunit \"Lib\"; \
             [Test] procedure Built() begin if L.ReadSetup() <> 'installed+initialized+from-file' then Error(L.ReadSetup()); end; \
             [Test] procedure Order() var O: Record \"Order Log\"; T: Text; begin \
               O.FindSet(); repeat T += O.What + ';'; until O.Next() = 0; \
               if T <> 'A-company;B-company;init;demo;' then Error(T); end; }",
        &dep,
        demo_company(Some(dir.clone())),
    );
    assert_eq!(outcome("Built"), Outcome::Pass);
    assert_eq!(outcome("Order"), Outcome::Pass);
    let _ = std::fs::remove_dir_all(&dir);
}

// Orchestrator decision (2026-10-22): BCApps' CI runs the DemoTool's codeunit 101899 without a client
// (Invoke-LegacyDemoDataTool), and 101900 ends with a Message (CreateDemonstrationData.Codeunit.al:133). While the company
// is built, a Message is accepted and written to the run log; Confirm and StrMenu stay refused, and the tests run after
// the refused step (ADR-083 decision 2, owner answer 4).
#[test]
fn a_message_while_the_company_is_built_is_accepted_and_a_confirm_is_not() {
    let main = "codeunit 50001 \"T\" { Subtype = Test; [Test] procedure Plain() begin end; }";
    let dep = format!(
        "{SETUP_DEP}
codeunit 50130 \"Build Company\" {{
  trigger OnRun() var L: Record \"Order Log\"; begin L.What := 'demo'; L.Insert(); Message('Built %1', 1); end; }}"
    );
    let outcome = with_company_data(main, &dep, demo_company(None));
    assert_eq!(outcome("Plain"), Outcome::Pass);
    for ui in ["if Confirm('Sure?') then;", "if StrMenu('A,B') = 0 then;"] {
        let dep = format!(
            "{SETUP_DEP}
codeunit 50130 \"Build Company\" {{
  trigger OnRun() begin {ui} end; }}"
        );
        let outcome = after_company_data(PLAIN_AND_FAILS, &dep, demo_company(None));
        assert!(
            ran_after_company_data(&outcome, "Build Company"),
            "{ui}: {:?}",
            outcome("Fails")
        );
    }
}

/// A company built in steps, as BCApps builds the Contoso company (`CompanyData::contoso`): a method of the first
/// codeunit, then the `OnRun` of the next, each committed on its own, without a client, in an evaluation company.
fn stepped_company() -> crate::company_data::CompanyData {
    let mut c = demo_company(None);
    c.method = Some("Setup".into());
    c.more_steps = vec![crate::company_data::CompanyStep {
        codeunit: 50131,
        name: "Tenant Step".into(),
        method: None,
    }];
    c.no_client = true;
    c.evaluation_company = true;
    c
}

const COMPANY_TABLE: &str = r#"
table 2000000006 Company { DataPerCompany = false;
  fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } }
  keys { key(PK; Name) { } } }
"#;

// BCApps build/scripts/ImportTestDataInBcContainer.ps1 (releases/29.0) :307-326: Company-Initialize, then each Contoso step
// through Invoke-NavContainerCodeunit, a session without a client (GuiAllowed false; owner decision 2026-10-23) that
// commits at its end; the Uncategorized company is created with -EvaluationCompany (:903).
#[test]
fn a_company_built_in_steps_runs_each_step_without_a_client_in_an_evaluation_company() {
    let dep = format!(
        "{SETUP_DEP}{COMPANY_TABLE}
codeunit 50130 \"Build Company\" {{
  trigger OnRun() var L: Record \"Order Log\"; begin L.What := 'onrun'; L.Insert(); end;
  procedure Setup() var L: Record \"Order Log\"; C: Record Company; begin
    L.What := 'setup gui:' + Format(GuiAllowed()); L.Insert();
    C.Get(CompanyName()); L.\"No.\" := 0; L.What := 'eval:' + Format(C.\"Evaluation Company\"); L.Insert(); end; }}
codeunit 50131 \"Tenant Step\" {{
  trigger OnRun() var L: Record \"Order Log\"; begin L.What := 'tenant gui:' + Format(GuiAllowed()); L.Insert(); end; }}"
    );
    let main = "codeunit 50001 \"T\" { Subtype = Test; \
         [Test] procedure Order() var O: Record \"Order Log\"; T: Text; begin \
           O.FindSet(); repeat T += O.What + ';'; until O.Next() = 0; \
           if T <> 'A-company;B-company;init;setup gui:No;eval:Yes;tenant gui:No;' then Error(T); end; \
         [Test] procedure TestsHaveAClient() begin if not GuiAllowed() then Error('no client'); end; \
         [Test] procedure Evaluation() var C: Record Company; begin C.Get(CompanyName()); if not C.\"Evaluation Company\" then Error('not evaluation'); end; }";
    let rt = company_data_runtime(main, &[("dep", &[], &dep)], stepped_company());
    let outcome = |n: &str| {
        rt.first_outcome(&CaseId {
            codeunit: 50001,
            name: n.into(),
        })
    };
    assert_eq!(outcome("Order"), Outcome::Pass);
    assert_eq!(outcome("TestsHaveAClient"), Outcome::Pass);
    assert_eq!(outcome("Evaluation"), Outcome::Pass);
    // The build relied on the session without a client: the run lists the assumption with the baseline.
    assert!(
        rt.phases
            .baseline_assumptions
            .iter()
            .any(|a| a == "contoso-build-no-client"),
        "{:?}",
        rt.phases.baseline_assumptions
    );
}

// ADR-083 decision 2 (owner answer 4): the tests run after the step that did not run to its end, marked.
#[test]
fn a_step_that_does_not_run_to_its_end_marks_every_test() {
    let dep = format!(
        "{SETUP_DEP}
table 50103 \"Tenant Log\" {{ DataPerCompany = false; fields {{ field(1; K; Integer) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50130 \"Build Company\" {{
  procedure Setup() var L: Record \"Order Log\"; begin L.What := 'setup'; L.Insert(); Debugger.Deactivate(); end; }}
codeunit 50131 \"Tenant Step\" {{
  trigger OnRun() var T: Record \"Tenant Log\"; begin T.K := 1; T.Insert(); end; }}"
    );
    let mut company = stepped_company();
    company.evaluation_company = false;
    let outcome = after_company_data(PLAIN_AND_FAILS, &dep, company.clone());
    assert!(
        ran_after_company_data(&outcome, "Build Company.Setup"),
        "{:?}",
        outcome("Fails")
    );
    // A step's method the codeunit does not have blocks the company too.
    let dep = format!(
        "{SETUP_DEP}
codeunit 50130 \"Build Company\" {{ procedure Other() begin end; }}
codeunit 50131 \"Tenant Step\" {{ trigger OnRun() begin end; }}"
    );
    let outcome = after_company_data(PLAIN_AND_FAILS, &dep, company);
    assert!(
        ran_after_company_data(&outcome, "has no method Setup"),
        "{:?}",
        outcome("Fails")
    );
}

// ADR-083 decision 2 (owner answer 4): the tests run after the company data codeunit that did not run to its end, marked.
#[test]
fn a_company_data_codeunit_that_does_not_run_to_its_end_marks_every_test() {
    let dep = format!(
        "{SETUP_DEP}
codeunit 50130 \"Build Company\" {{
  trigger OnRun() var L: Record \"Order Log\"; begin L.What := 'demo'; L.Insert(); Debugger.Deactivate(); end; }}"
    );
    let outcome = after_company_data(PLAIN_AND_FAILS, &dep, demo_company(None));
    assert!(
        ran_after_company_data(&outcome, "Build Company.OnRun"),
        "{:?}",
        outcome("Fails")
    );
    // A codeunit the program does not have: the same.
    let outcome = after_company_data(PLAIN_AND_FAILS, SETUP_DEP, demo_company(None));
    assert!(
        ran_after_company_data(&outcome, "no dependency app has codeunit 50130"),
        "{:?}",
        outcome("Fails")
    );
}
