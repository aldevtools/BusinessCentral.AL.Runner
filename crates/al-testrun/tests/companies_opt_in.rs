//! ADR-046 step B: the `--companies` opt-in. The run declares the companies of its database; the per-company install code
//! of the apps under test runs once in each, the session company first, then the per-database part
//! (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder; corpus:"LT AV Install Order"/InstallCodeunit_PerDatabaseAndPerCompany_OrderAndCount). The
//! company list is a setting of the process (`al_testrun::host::set_companies`), so these tests have a binary of their own,
//! and every test in it declares the same list.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_vm::Engine;
use std::sync::Arc;

const SESSION: &str = "CRONUS International Ltd.";
const OTHER: &str = "My Company";

/// The app id of Microsoft's Base Application.
const BASE_APP: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";

const COMPANY_TABLE: &str = "table 2000000006 Company { DataPerCompany = false;
  fields { field(1; Name; Text[30]) { } field(2; \"Evaluation Company\"; Boolean) { } field(3; \"Display Name\"; Text[250]) { } field(8000; Id; Guid) { } } }";

struct SelectedBackup;

impl al_host::testdata::TableProvider for SelectedBackup {
    fn company(&self) -> &str {
        SESSION
    }

    fn companies(&self) -> Vec<String> {
        vec![SESSION.into(), OTHER.into(), "Unselected".into()]
    }

    fn known_companies(&self) -> Option<Vec<String>> {
        Some(vec![SESSION.into(), OTHER.into()])
    }

    fn source(&self) -> String {
        "selected.bak".into()
    }

    fn read(
        &self,
        _: &al_host::testdata::TableRequest,
    ) -> Result<Arc<al_host::testdata::TableRows>, al_host::testdata::TableError> {
        Err(al_host::testdata::TableError::Absent)
    }
}

/// The outcomes of the test codeunit of `apps` (id, dependencies, source); the last app holds it.
fn outcomes_of_apps(apps: &[(&str, &[&str], &str)]) -> Vec<(String, Outcome)> {
    outcomes_with_data(apps, None)
}

/// [`outcomes_of_apps`] on a database restored from `data` (the test data of the run).
fn outcomes_with_data(
    apps: &[(&str, &[&str], &str)],
    data: Option<Arc<dyn al_host::testdata::TableProvider>>,
) -> Vec<(String, Outcome)> {
    outcomes_with_baseline(apps, data, false)
}

fn outcomes_with_baseline(
    apps: &[(&str, &[&str], &str)],
    data: Option<Arc<dyn al_host::testdata::TableProvider>>,
    run_dependency_baseline: bool,
) -> Vec<(String, Outcome)> {
    let (engine, l, baseline, oi) = compiled(apps, data, run_dependency_baseline);
    al_testrun::runtime::run_codeunit_from(&engine, &l, oi, baseline.as_ref().map(|b| &b.baseline))
}

/// `apps` compiled over `data`, with the install baseline of the dependency apps when `run_dependency_baseline`, and the
/// object index of the test codeunit.
fn compiled(
    apps: &[(&str, &[&str], &str)],
    data: Option<Arc<dyn al_host::testdata::TableProvider>>,
    run_dependency_baseline: bool,
) -> (
    Arc<Engine>,
    al_sema::lower::Lowered,
    Option<al_testrun::baseline::BaselineRun>,
    usize,
) {
    al_testrun::host::set_companies(al_host::Companies::List(vec![SESSION.into(), OTHER.into()]));
    // The app with id `dep` is a dependency app (ADR-013), the others are under test.
    let roots = al_sema::check::Roots {
        baseline: run_dependency_baseline,
        company_install_events: data
            .as_ref()
            .and_then(|data| data.known_companies())
            .is_some_and(|companies| companies.len() > 1),
        ..Default::default()
    };
    let (ws, l) = al_sema::lower::compile_apps_with(
        apps.iter()
            .map(|(id, deps, src)| AppSource {
                id: (*id).into(),
                name: (*id).into(),
                dependencies: deps.iter().map(|d| (*d).to_string()).collect(),
                files: vec![(format!("{id}.al"), (*src).into())],
            })
            .collect(),
        apps.iter()
            .map(|(id, _, _)| {
                if *id == "dep" || *id == BASE_APP {
                    al_sema::AppKind::Dependency
                } else {
                    al_sema::AppKind::Workspace
                }
            })
            .collect(),
        &Default::default(),
        None,
        roots,
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let mut engine = Engine::new(l.program.clone(), blocked);
    Arc::get_mut(&mut engine).expect("a new engine").test_data = data.map(al_host::testdata::TestData::new);
    let baseline = run_dependency_baseline
        .then(|| al_testrun::baseline::run(&engine, &l, None, al_testrun::host::RunClock::begin()))
        .flatten();
    assert!(
        !run_dependency_baseline || baseline.is_some(),
        "expected dependency install roots"
    );
    if let Some(baseline) = &baseline {
        Arc::get_mut(&mut engine).expect("baseline session dropped").unseeded = baseline
            .unseeded
            .iter()
            .map(|(&table, reason)| (table as usize, Arc::from(reason.as_str())))
            .collect();
    }
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| {
            o.properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.eq_ignore_ascii_case("Test"))
        })
        .expect("a test codeunit");
    (engine, l, baseline, oi)
}

fn outcomes(src: &str) -> Vec<(String, Outcome)> {
    outcomes_of_apps(&[("a", &[], src)])
}

fn all_pass(o: &[(String, Outcome)]) {
    for (name, x) in o {
        assert_eq!(*x, Outcome::Pass, "{name}: {o:?}");
    }
}

// Step 1 (A6): one Company row per declared company, in key order; the other company's Evaluation Company is No and its
// Display Name empty (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder). Without test data the run models the corpus CI database, whose session
// company is an evaluation company (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder, amendment 4).
#[test]
fn the_company_table_holds_the_declared_companies() {
    let o = outcomes(&format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure Names() var C: Record Company; N: Integer; S: Text; begin
                if C.FindSet() then repeat N += 1; S += C.Name + '|' + C.\"Display Name\" + '|' + Format(C.\"Evaluation Company\") + ';'; until C.Next() = 0;
                if S <> 'CRONUS International Ltd.||Yes;My Company||No;' then Error('%1', S);
            end;
            [Test] procedure ChangeCompanyToTheOther() var C: Record Company; begin
                if not C.ChangeCompany('My Company') then Error('no My Company');
                if C.ChangeCompany('Not Declared') then Error('a company that is not declared');
            end; }}"
    ));
    all_pass(&o);
}

// Step 4a and 4b: the per-company install code of the app under test runs in each declared company, session company
// first, with CompanyName() that company; then the per-database part once, with CompanyName() empty
// (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder, corpus:"LT AV Install Order"/InstallCodeunit_PerDatabaseAndPerCompany_OrderAndCount). A shared table the per-company code writes is answered under the
// opt-in (decision 4c does not apply), and a per-company table of the app holds its row in each company.
#[test]
fn per_company_install_code_runs_in_each_declared_company_then_per_database() {
    let o = outcomes(&format!(
        "{COMPANY_TABLE}
        table 60900 Log {{ DataPerCompany = false; fields {{ field(1; Id; Integer) {{ AutoIncrement = true; }} field(2; Info; Text[50]) {{ }} field(3; Ev; Text[30]) {{ }} }} }}
        table 60901 Seed {{ fields {{ field(1; K; Code[20]) {{ }} field(2; Info; Text[50]) {{ }} }} }}
        codeunit 60905 Subs {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
            local procedure PerCompany() var R: Record Log; S: Record Seed; begin
                R.Info := CompanyName(); R.Ev := 'company'; R.Insert();
                S.K := 'COMPANY1'; S.Info := CompanyName(); S.Insert(); end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerDatabase', '', false, false)]
            local procedure PerDatabase() var R: Record Log; begin R.Info := CompanyName(); R.Ev := 'database'; R.Insert(); end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure LogRows() var R: Record Log; S: Text; begin
                R.SetCurrentKey(Id);
                if R.FindSet() then repeat S += Format(R.Id) + ':' + R.Ev + '@' + R.Info + ';'; until R.Next() = 0;
                if S <> '1:company@CRONUS International Ltd.;2:company@My Company;3:database@;' then Error('%1', S);
            end;
            [Test] procedure SeedInEachCompany() var S: Record Seed; begin
                S.Get('COMPANY1'); if S.Info <> CompanyName() then Error('session %1', S.Info);
                S.ChangeCompany('My Company'); S.Get('COMPANY1'); if S.Info <> 'My Company' then Error('other %1', S.Info);
                if S.Count() <> 1 then Error('rows %1', S.Count());
            end; }}"
    ));
    all_pass(&o);
}

#[test]
fn install_code_gets_fresh_single_instances_in_each_company_and_database() {
    let o = outcomes(&format!(
        "{COMPANY_TABLE}
        table 60900 Log {{ DataPerCompany = false; fields {{ field(1; Id; Integer) {{ AutoIncrement = true; }} field(2; Company; Text[30]) {{ }} field(3; N; Integer) {{ }} }} }}
        codeunit 60904 Cache {{ SingleInstance = true; var N: Integer; procedure Next(): Integer begin N += 1; exit(N); end; }}
        codeunit 60905 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var C: Codeunit Cache; R: Record Log; begin
                R.Company := CompanyName(); R.N := C.Next(); R.Insert();
            end;
            trigger OnInstallAppPerDatabase() var C: Codeunit Cache; R: Record Log; begin
                R.Company := CompanyName(); R.N := C.Next(); R.Insert();
            end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure EveryInstallStartsFresh() var R: Record Log; S: Text; begin
                R.SetCurrentKey(Id);
                if R.FindSet() then repeat S += Format(R.Id) + ':' + R.Company + ':' + Format(R.N) + ';'; until R.Next() = 0;
                if S <> '1:CRONUS International Ltd.:1;2:My Company:1;3::1;' then Error('%1', S);
            end; }}"
    ));
    all_pass(&o);
}

#[test]
fn each_test_codeunit_starts_with_fresh_single_instance_state() {
    let src = format!(
        "{COMPANY_TABLE}
        codeunit 60904 Cache {{ SingleInstance = true; var N: Integer; procedure Next(): Integer begin N += 1; exit(N); end; }}
        codeunit 60102 First {{ Subtype = Test; [Test] procedure StartsAtOne() var C: Codeunit Cache; begin if C.Next() <> 1 then Error('first codeunit was not fresh'); end; }}
        codeunit 60103 Second {{ Subtype = Test; [Test] procedure StartsAtOne() var C: Codeunit Cache; begin if C.Next() <> 1 then Error('second codeunit was not fresh'); end; }}"
    );
    al_testrun::host::set_companies(al_host::Companies::List(vec![SESSION.into(), OTHER.into()]));
    let rt = al_testrun::runtime::CorpusRuntime::run_for_apps(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: Vec::new(),
            files: vec![("main.al".into(), src)],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
    );
    for (codeunit, name) in [(60102, "StartsAtOne"), (60103, "StartsAtOne")] {
        assert_eq!(
            rt.first_outcome(&al_testrun::CaseId {
                codeunit,
                name: name.into(),
            }),
            Outcome::Pass
        );
    }
}

// Dependency installs on a selected backup use each selected company, but Company-Initialize remains in the session
// company (corpus:"LT BF Install Tests"/Companies_BaseTableRows_ReadFromATest; ADR-046 decision 2).
#[test]
fn dependency_install_code_runs_per_selected_company_and_company_initialize_stays_in_session() {
    let dep = r#"
        table 60800 DepSetup { fields { field(1; K; Code[20]) { } field(2; Company; Text[30]) { } } keys { key(PK; K) { } } }
        table 60801 SharedSetup { DataPerCompany = false; fields { field(1; K; Code[20]) { } field(2; Company; Text[30]) { } } keys { key(PK; K) { } } }
        table 60802 Opened { fields { field(1; K; Code[30]) { } field(2; Company; Text[30]) { } } keys { key(PK; K) { } } }
        codeunit 60905 Installer { Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record DepSetup; begin
                S.K := 'COMPANY'; S.Company := CompanyName(); S.Insert();
            end;
            trigger OnInstallAppPerDatabase() var S: Record SharedSetup; begin
                S.K := 'DATABASE'; S.Company := CompanyName(); S.Insert();
            end; }
        codeunit 60906 CompanyOpenSubscriber {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure OpenCompany() var S: Record Opened; begin
                if not S.Get('OPEN') then begin S.K := 'OPEN'; S.Company := CompanyName(); S.Insert(); end;
            end; }
        codeunit 2 "Company-Initialize" { trigger OnRun() var S: Record DepSetup; begin
            S.K := 'INITIALIZED'; S.Company := CompanyName(); S.Insert();
        end; }"#;
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure EachSelectedCompany() var S: Record DepSetup; begin
                if not S.Get('COMPANY') then Error('session install missing');
                if S.Company <> 'CRONUS International Ltd.' then Error('session %1', S.Company);
                S.ChangeCompany('My Company');
                if not S.Get('COMPANY') then Error('other install missing');
                if S.Company <> 'My Company' then Error('other %1', S.Company);
                if S.Get('INITIALIZED') then Error('Company-Initialize ran outside the session company');
            end;
            [Test] procedure PerDatabaseRunsOnceWithFreshSingleInstance() var S: Record SharedSetup; begin
                if not S.Get('DATABASE') then Error('database install missing');
                if S.Company <> '' then Error('database %1', S.Company);
            end;
            [Test] procedure CompanyTriggersRunInEachSelectedCompany() var S: Record Opened; begin
                if not S.Get('OPEN') then Error('session company trigger missing');
                if S.Company <> 'CRONUS International Ltd.' then Error('session company %1', S.Company);
                S.ChangeCompany('My Company');
                if not S.Get('OPEN') then Error('other company trigger missing');
                if S.Company <> 'My Company' then Error('other company %1', S.Company);
            end; }}"
    );
    let o = outcomes_with_baseline(
        &[(BASE_APP, &[], dep), ("main", &[BASE_APP], &main)],
        Some(Arc::new(SelectedBackup)),
        true,
    );
    all_pass(&o);
}

/// Al-runner issue 6924: the log line "N of M install roots ran to their end" counted runs, and a root of an install session
/// runs once per selected company, so N passed M ("130 of 73"). It counts roots.
#[test]
fn the_install_roots_that_ran_to_their_end_never_outnumber_the_roots() {
    let dep = "codeunit 60905 Installer { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }";
    let main = format!("{COMPANY_TABLE} codeunit 60102 T {{ Subtype = Test; [Test] procedure P() begin end; }}");
    let (_, _, run, _) = compiled(
        &[(BASE_APP, &[], dep), ("main", &[BASE_APP], &main)],
        Some(Arc::new(SelectedBackup)),
        true,
    );
    let run = run.expect("the dependency baseline ran");
    assert!(run.total > 0, "no roots");
    assert!(
        run.ran <= run.total,
        "{} of {} roots ran to their end",
        run.ran,
        run.total
    );
}

/// Review of PR 9933 (al-runner issue 6924): a root that ran in the session company but whose company in another company was
/// stopped by a Company Triggers subscriber that raised an error did not run to its end there: it is not counted as complete.
#[test]
fn an_install_root_stopped_by_company_triggers_in_one_company_is_not_counted_as_complete() {
    let dep = r#"
        codeunit 60905 Installer { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60906 OpenSubscriber {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure OpenCompany() begin
                if CompanyName() = 'My Company' then Error('refused in the other company');
            end; }"#;
    let main = format!("{COMPANY_TABLE} codeunit 60102 T {{ Subtype = Test; [Test] procedure P() begin end; }}");
    let (_, _, run, _) = compiled(
        &[(BASE_APP, &[], dep), ("main", &[BASE_APP], &main)],
        Some(Arc::new(SelectedBackup)),
        true,
    );
    let run = run.expect("the dependency baseline ran");
    assert_eq!(run.ran, 0, "of {} roots, ran to their end: {:?}", run.total, run.notes);
}

#[test]
fn a_selected_backup_company_does_not_bypass_the_unseeded_refusal() {
    let dep = r#"
        table 60800 DepSetup { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
        codeunit 60905 Installer { Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record DepSetup; begin
                S.K := 'SEEDED'; S.Insert(); Error('installation stopped');
            end; }"#;
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure ReadOtherCompany() var S: Record DepSetup; begin
                S.ChangeCompany('My Company'); if S.IsEmpty() then;
            end; }}"
    );
    let o = outcomes_with_baseline(
        &[(BASE_APP, &[], dep), ("main", &[BASE_APP], &main)],
        Some(Arc::new(SelectedBackup)),
        true,
    );
    assert!(
        matches!(&o[0].1, Outcome::NotRun(r) if r.contains("install baseline could not create them")),
        "{o:?}"
    );
}

// Decision 5: under the opt-in, dependency apps stay in the session company. A per-company table of a dependency app read
// in the other declared company is refused; the same table in the session company is answered.
#[test]
fn a_dependency_table_in_the_other_company_is_refused() {
    let dep = "table 60800 DepSetup { fields { field(1; K; Code[10]) { } } }";
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure SessionCompany() var R: Record DepSetup; begin R.K := 'D'; R.Insert(); R.Get('D'); end;
            [Test] procedure OtherCompany() var R: Record DepSetup; begin R.ChangeCompany('My Company'); R.K := 'D'; R.Insert(); end; }}"
    );
    let o = outcomes_of_apps(&[("dep", &[], dep), ("main", &["dep"], &main)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(
        matches!(&o[1].1, Outcome::NotRun(r) if r.contains("My Company") && r.contains("decision 5")),
        "{o:?}"
    );
}

// Decisions 5 and 6 inside install code: a per-company install routine of the app under test that reads a dependency
// table runs in the session company and stops in the other company. What it would have written there is not known in that
// company only: a per-company table is answered in the session company and refused in the other one; a shared table is
// refused everywhere.
#[test]
fn install_code_that_reads_a_dependency_table_stops_in_the_other_company_only() {
    let dep = "table 60800 DepSetup { fields { field(1; K; Code[10]) { } } }";
    let main = format!(
        "{COMPANY_TABLE}
        table 60901 Seed {{ fields {{ field(1; K; Code[20]) {{ }} field(2; N; Integer) {{ }} }} }}
        table 60902 Shared {{ DataPerCompany = false; fields {{ field(1; K; Code[40]) {{ }} }} }}
        codeunit 60905 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var D: Record DepSetup; S: Record Seed; Sh: Record Shared;
            begin S.K := 'X'; S.N := D.Count(); S.Insert(); Sh.K := CompanyName(); Sh.Insert(); end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure SeedInTheSessionCompany() var S: Record Seed; begin S.Get('X'); if S.Count() <> 1 then Error('rows'); end;
            [Test] procedure SeedInTheOtherCompany() var S: Record Seed; begin S.ChangeCompany('My Company'); if S.IsEmpty() then; end;
            [Test] procedure SharedEverywhere() var Sh: Record Shared; begin if Sh.Count() <> 1 then Error('rows'); end; }}"
    );
    let o = outcomes_of_apps(&[("dep", &[], dep), ("main", &["dep"], &main)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(
        matches!(&o[1].1, Outcome::NotRun(r) if r.contains("My Company") && r.contains("decision 6")),
        "{o:?}"
    );
    // ADR-083 decision 2: the shared table is not known everywhere; the test that reads it runs after the refused install
    // code (a flagged pass: the row the other company's run would add is missing).
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
}

/// Base Application's tables the corpus pins for "My Company" (CDS Connection Setup holds no row there) and one table that
/// holds rows of a content no test pins (Report Selections, 2 rows).
const BASE_TABLES: &str = "table 7200 \"CDS Connection Setup\" { fields { field(1; \"Primary Key\"; Code[20]) { } field(2; \"Server Address\"; Text[250]) { } } }
    table 77 \"Report Selections\" { fields { field(1; Usage; Integer) { } field(2; Sequence; Code[10]) { } } }";

// ADR-046 amendment 4: "My Company" of the corpus CI database holds no CDS Connection Setup row
// (corpus:"LT BF Install Tests", SecondCompany_CdsConnectionSetup_ComparedWithSessionCompany, corpus PR
// 804). Under the opt-in, a run without test data answers the table there as empty: what install code and tests write
// there is what it holds. A Base Application table that holds rows of unpinned content there stays refused.
#[test]
fn a_base_table_pinned_empty_in_my_company_starts_empty_there() {
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure CdsInMyCompany() var Cds: Record \"CDS Connection Setup\"; Here: Record \"CDS Connection Setup\"; begin
                Here.\"Server Address\" := 'session'; Here.Insert();
                Cds.ChangeCompany('My Company');
                if not Cds.IsEmpty() then Error('not empty');
                if Cds.Count() <> 0 then Error('count %1', Cds.Count());
                Cds.\"Server Address\" := 'other'; Cds.Insert();
                Cds.Get(); if Cds.\"Server Address\" <> 'other' then Error('other %1', Cds.\"Server Address\");
                Here.Get(); if Here.\"Server Address\" <> 'session' then Error('session %1', Here.\"Server Address\");
            end;
            [Test] procedure ReportSelectionsInMyCompany() var R: Record \"Report Selections\"; begin
                R.ChangeCompany('My Company'); if R.IsEmpty() then;
            end; }}"
    );
    let o = outcomes_of_apps(&[(BASE_APP, &[], BASE_TABLES), ("main", &[BASE_APP], &main)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(
        matches!(&o[1].1, Outcome::NotRun(r) if r.contains("My Company") && r.contains("Report Selections")),
        "{o:?}"
    );
}

// "My Company" of the corpus CI database holds no CRM Connection Setup row either
// (record/BfInstallTests.al, SecondCompany_CrmConnectionSetup_ComparedWithSessionCompany, corpus
// issue 811, :317-318): under the opt-in a run without test data answers it as empty there.
#[test]
fn crm_connection_setup_starts_empty_in_my_company() {
    let base = "table 5330 \"CRM Connection Setup\" { fields { field(1; \"Primary Key\"; Code[20]) { } } }";
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure CrmInMyCompany() var Crm: Record \"CRM Connection Setup\"; begin
                Crm.ChangeCompany('My Company');
                if not Crm.IsEmpty() then Error('not empty');
                if Crm.Count() <> 0 then Error('count %1', Crm.Count());
            end; }}"
    );
    let o = outcomes_of_apps(&[(BASE_APP, &[], base), ("main", &[BASE_APP], &main)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

/// The outcomes, with the assumptions each run relied on, of one test that reads table `name` in "My Company" on a run of
/// version `bc` (none: a run without a version). `base` declares the table in Base Application.
fn read_in_my_company(base: &str, name: &str, bc: Option<&str>) -> (Outcome, Vec<&'static str>) {
    read_after("", base, name, bc, true)
}

/// Statements that delete "My Company" and insert it again.
const REMAKE: &str = "C.Get('My Company'); C.Delete(); C.Init(); C.Name := 'My Company'; C.Insert();";

/// [`read_in_my_company`] after the statements `first` (`C`: the Company table), on a run that knows its database for one
/// of W1 (`w1`) or not.
fn read_after(first: &str, base: &str, name: &str, bc: Option<&str>, w1: bool) -> (Outcome, Vec<&'static str>) {
    read_installed("", first, base, name, bc, w1)
}

/// [`read_after`] with further objects of the app under test, which run as it installs.
fn read_installed(
    objects: &str,
    first: &str,
    base: &str,
    name: &str,
    bc: Option<&str>,
    w1: bool,
) -> (Outcome, Vec<&'static str>) {
    let main = format!(
        "{COMPANY_TABLE}
        {objects}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure Read() var C: Record Company; R: Record \"{name}\"; begin
                {first}
                R.ChangeCompany('My Company');
                if not R.IsEmpty() then Error('not empty');
                if R.Count() <> 0 then Error('count %1', R.Count());
            end; }}"
    );
    let (mut engine, l, _, oi) = compiled(&[(BASE_APP, &[], base), ("main", &[BASE_APP], &main)], None, false);
    let e = Arc::get_mut(&mut engine).expect("a new engine");
    e.target = bc.map(|v| al_version::Target::for_bc(al_version::BcVersion::parse(v).expect("a version")));
    e.w1_database = w1;
    let mut hits = Vec::new();
    let isolation = al_testrun::isolation::TestIsolation::Codeunit;
    let mut o = al_testrun::runtime::run_codeunit_each_test_alone(&engine, &l, oi, isolation, &mut hits);
    let marks = hits.into_iter().flat_map(|(_, marks)| marks);
    (o.remove(0).1, marks.map(|a| a.info().id).collect())
}

/// A test with the statements `body` (`C`: the Company table) under Disabled isolation. Worker writes a row that names its
/// company, Failing ends with an error, Nested starts a session of its own, Deleting deletes the row of the test's company.
fn start_sessions(body: &str) -> (Outcome, Vec<&'static str>) {
    let (engine, l, oi) = sessions_module(&start_test(body));
    let mut hits = Vec::new();
    let isolation = al_testrun::isolation::TestIsolation::Disabled;
    let mut o = al_testrun::runtime::run_codeunit_each_test_alone(&engine, &l, oi, isolation, &mut hits);
    let marks = hits.into_iter().flat_map(|(_, marks)| marks);
    (o.remove(0).1, marks.map(|a| a.info().id).collect())
}

/// The test method `Start` of [`start_sessions`] with the statements `body`.
fn start_test(body: &str) -> String {
    format!(
        "[Test] procedure Start() var C: Record Company; S: Record Seen; L: Record Local; R: RecordRef; Id: Integer; begin {body} end;"
    )
}

/// The apps of [`start_sessions`] with the test methods `tests` in the test codeunit, and its object index.
fn sessions_module(tests: &str) -> (Arc<Engine>, al_sema::lower::Lowered, usize) {
    let main = format!(
        "{COMPANY_TABLE}
        table 60110 Seen {{ DataPerCompany = false; fields {{ field(1; Name; Text[30]) {{ }} }} }}
        codeunit 60111 Worker {{ trigger OnRun() var S: Record Seen; begin S.Name := CompanyName(); S.Insert(); end; }}
        codeunit 60112 Failing {{ trigger OnRun() begin Error('failed'); end; }}
        codeunit 60113 Nested {{ trigger OnRun() var Id: Integer; begin StartSession(Id, Codeunit::Worker); end; }}
        codeunit 60115 Deleting {{ trigger OnRun() var C: Record Company; begin C.Get('{SESSION}'); C.Delete(); end; }}
        codeunit 60121 German {{ trigger OnRun() var S: Record Seen; begin GlobalLanguage(1031); asserterror S.Get('none'); end; }}
        codeunit 60122 Copying {{ trigger OnRun() begin Database.CopyCompany('{SESSION}', 'My Company'); end; }}
        table 60116 Local {{ fields {{ field(1; K; Integer) {{ }} }} }}
        codeunit 60117 Counting {{ trigger OnRun() var L: Record Local; S: Record Seen; begin S.Name := Format(L.Count()); S.Insert(); end; }}
        codeunit 60118 DeletingOwn {{ trigger OnRun() var C: Record Company; begin C.Name := 'My Company '; C.Delete(); end; }}
        codeunit 60119 DeletingTest {{ trigger OnRun() var C: Record Company; begin C.Name := '{SESSION} '; C.Delete(); end; }}
        codeunit 60120 RenamingOwn {{ trigger OnRun() var C: Record Company; begin C.Name := 'My Company '; C.Rename('Moved'); end; }}
        codeunit 60114 T {{ Subtype = Test; {tests} }}"
    );
    let (engine, l, _, oi) = compiled(&[("main", &[], &main)], None, false);
    (engine, l, oi)
}

// A declared company that was deleted and inserted again takes a session like any other
// (corpus-pr3187:"LT OC Remade Company Tests"/RemadeCompany_IsEmptyAndTakesASession); a deleted one stays refused.
#[test]
fn a_session_starts_in_a_remade_company_and_not_in_a_deleted_one() {
    let start = "Commit(); StartSession(Id, Codeunit::Worker, 'My Company'); S.Get('My Company');";
    for first in ["", REMAKE] {
        let (o, marks) = start_sessions(&format!("{first} {start}"));
        assert_eq!(o, Outcome::Pass, "first {first:?}");
        assert!(marks.contains(&"started-session-other-company"), "{marks:?}");
    }
    let (o, _) = start_sessions(&format!("C.Get('My Company'); C.Delete(); {start}"));
    assert!(
        matches!(&o, Outcome::NotRun(r) if r.contains("a session in another company (not pinned)")),
        "{o:?}"
    );
}

// A delete through a name with trailing blanks deletes the company's row, and its rows go with it: the company made again
// starts empty. A rename through such a name takes the rows to the new name. Assumption
// `company-row-name-trailing-blank` (corpus-pr3235:"Probe Chg Company Blank Name"): such a pass is marked.
#[test]
fn a_company_named_with_trailing_blanks_loses_or_moves_its_rows() {
    let marked = |marks: &[&str]| marks.contains(&"company-row-name-trailing-blank");
    let written = "L.ChangeCompany('My Company'); L.Insert(); Commit(); C.Name := 'My Company ';";
    let again = "C.Init(); C.Name := 'My Company'; C.Insert(); Commit(); L.Reset();";
    let counted = "StartSession(Id, Codeunit::Counting, 'My Company'); S.Get('0');";
    let reference = "R.Open(Database::Company); R.Field(1).Value := 'My Company '; R.Delete();";
    for gone in ["C.Delete();", "C.Delete(true);", "C.Rename('Moved');", reference] {
        let (o, marks) = start_sessions(&format!("{written} {gone} {again} {counted}"));
        assert_eq!(o, Outcome::Pass, "{gone}");
        assert!(marked(&marks), "{gone}: {marks:?}");
    }
    let moved = "L.ChangeCompany('Moved'); if L.Count() <> 1 then Error('moved %1', L.Count());";
    let (o, marks) = start_sessions(&format!("{written} C.Rename('Moved'); {moved}"));
    assert_eq!(o, Outcome::Pass);
    assert!(marked(&marks), "{marks:?}");
    let exact = "C.Name := 'My Company'; C.Delete();";
    let (o, marks) = start_sessions(exact);
    assert_eq!((o, marked(&marks)), (Outcome::Pass, false), "{marks:?}");
}

// The test session keeps what it did with its own company's row under a name with trailing blanks: the row goes, the rows
// of the company stay.
#[test]
fn the_test_session_keeps_its_rows_when_its_row_goes_through_a_name_with_trailing_blanks() {
    for gone in ["C.Delete();", "C.Rename('Moved');"] {
        let body = format!(
            "L.Insert(); C.Name := '{SESSION} '; {gone} if C.Get('{SESSION}') then Error('the row stayed');
             if L.Count() <> 1 then Error('rows %1', L.Count());"
        );
        let (o, _) = start_sessions(&body);
        assert_eq!(o, Outcome::Pass, "{gone}");
    }
}

// A session in another company gets the refusal of the exact name for the row of its own company and of the test's.
#[test]
fn a_session_in_another_company_does_not_delete_or_rename_a_company_in_use_through_trailing_blanks() {
    for (codeunit, why) in [
        (
            "DeletingOwn",
            "Delete of the session company's row in the Company table",
        ),
        (
            "DeletingTest",
            "Delete of the session company's row in the Company table",
        ),
        ("RenamingOwn", "renaming selected company My Company"),
    ] {
        let body = format!("Commit(); StartSession(Id, Codeunit::{codeunit}, 'My Company');");
        let (o, _) = start_sessions(&body);
        assert!(matches!(&o, Outcome::NotRun(r) if r.contains(why)), "{codeunit}: {o:?}");
    }
}

// What no corpus test measures: a start from a session in another company, and such a session that ends with an error or
// deletes the row of the test's company.
#[test]
fn an_unmeasured_start_around_a_session_in_another_company_is_refused() {
    for (codeunit, why) in [
        ("Nested", "a session started from a session in another company"),
        ("Failing", "an error in the new session"),
        ("Deleting", "Delete of the session company's row in the Company table"),
    ] {
        let body = format!("Commit(); StartSession(Id, Codeunit::{codeunit}, 'My Company');");
        let (o, _) = start_sessions(&body);
        assert!(matches!(&o, Outcome::NotRun(r) if r.contains(why)), "{codeunit}: {o:?}");
    }
}

// Two reads of which a cell shows that BC answers another value (corpus-pr2924:"LT SHV Tests"/StartedSession_OTHERCOMP_TEST,
// issue 12841; corpus-pr2924:"LT SHV Tests"/StartedSession_VARCOMP_TEST, issue 11772): a test that makes one, itself or in a
// session it starts in its own company, and starts a session in another company is not run, as on main, whichever comes
// first. Without the start, or with a start in its own company only, the read stays main's.
#[test]
fn a_test_with_a_known_wrong_read_starts_no_session_in_another_company() {
    let missing_row = "Id := GlobalLanguage(); GlobalLanguage(1031); asserterror S.Get('none'); GlobalLanguage(Id);";
    let english = "a record error was built in English";
    let elsewhere = "Commit(); StartSession(Id, Codeunit::Worker, 'My Company');";
    for (read, why) in [
        (
            "if ApplicationArea() = '' then;",
            "ApplicationArea() answered an empty text",
        ),
        (missing_row, english),
        ("Commit(); StartSession(Id, Codeunit::German);", english),
    ] {
        for body in [format!("{read} {elsewhere}"), format!("{elsewhere} {read}")] {
            let (o, _) = start_sessions(&body);
            assert!(
                matches!(&o, Outcome::NotRun(r) if r.contains("a session in another company") && r.contains(why)),
                "{body}: {o:?}"
            );
        }
        let (o, _) = start_sessions(&format!("{read} Commit(); StartSession(Id, Codeunit::Worker);"));
        assert_eq!(o, Outcome::Pass, "{why}, own company");
    }
}

// The error of a Get by one Code value is German where BC's is (corpus-pr2924:"LT SHV Tests"/StartedSession_VARCOMP_TEST), so
// it closes no start. The same Get under a language without a cell does, and so does one in another company.
#[test]
fn a_get_error_in_the_language_of_the_session_is_no_wrong_read() {
    al_testrun::host::set_companies(al_host::Companies::List(vec![SESSION.into(), OTHER.into()]));
    let elsewhere = "Commit(); StartSession(Id, Codeunit::Worker, 'My Company');";
    for (first, language, passes) in [
        ("", 1031, true),
        ("", 1036, false),
        ("K.ChangeCompany('My Company');", 1031, false),
    ] {
        let read = format!(
            "{first} Id := GlobalLanguage(); GlobalLanguage({language}); asserterror K.Get('NONE'); GlobalLanguage(Id);"
        );
        for body in [format!("{read} {elsewhere}"), format!("{elsewhere} {read}")] {
            let src = format!(
                "{COMPANY_TABLE}
                table 60123 Coded {{ fields {{ field(1; K; Code[20]) {{ }} }} }}
                codeunit 60131 Worker {{ trigger OnRun() begin end; }}
                codeunit 60132 T {{ Subtype = Test; RequiredTestIsolation = Disabled;
                    [Test] procedure Start() var K: Record Coded; Id: Integer; begin {body} end; }}"
            );
            let o = run_on_the_hub(src, false).results()[0].outcome.clone();
            assert_eq!(o == Outcome::Pass, passes, "{body}: {o:?}");
        }
    }
}

// A later test method of the same session can use a value an earlier one kept, so the wrong read lasts as long as the session.
#[test]
fn a_known_wrong_read_of_an_earlier_test_method_lets_no_later_one_start_in_another_company() {
    let later = "[Test] procedure Later() var Id: Integer; begin Commit(); StartSession(Id, Codeunit::Worker, 'My Company'); end;";
    let isolation = al_testrun::isolation::TestIsolation::Disabled;
    for (first, refused) in [("if ApplicationArea() = '' then;", true), ("", false)] {
        let (engine, l, oi) = sessions_module(&format!("{} {later}", start_test(first)));
        let o = al_testrun::runtime::run_codeunit_isolated(&engine, &l, oi, None, isolation);
        assert_eq!(o[0].1, Outcome::Pass, "{first}");
        let later_is_refused =
            matches!(&o[1].1, Outcome::NotRun(r) if r.contains("ApplicationArea() answered an empty text"));
        assert_eq!(
            (later_is_refused, o[1].1 == Outcome::Pass),
            (refused, !refused),
            "{first}: {:?}",
            o[1]
        );
    }
}

/// The app `src` on BC's TestRunnerHub: each codeunit under its RequiredTestIsolation.
fn run_on_the_hub(src: String, strict_order: bool) -> al_testrun::runtime::CorpusRuntime {
    let app = AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec![],
        files: vec![("main.al".into(), src)],
    };
    al_testrun::runtime::CorpusRuntime::run_suites_with(
        vec![app],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[al_testrun::runtime::SuiteRun::everything()],
        &al_testrun::runtime::RunOptions {
            required_isolation: true,
            strict_order,
            ..Default::default()
        },
    )
}

// A later codeunit reads the rows an earlier Disabled one committed, which can hold the wrong value, so the fact goes
// with those rows: in the default order mode, where each codeunit has fresh single instances, and under `--strict-order`.
// It also passes through a Disabled codeunit between the two that gets no wrong value itself.
#[test]
fn a_known_wrong_read_of_an_earlier_codeunit_lets_no_later_one_start_in_another_company() {
    al_testrun::host::set_companies(al_host::Companies::List(vec![SESSION.into(), OTHER.into()]));
    let run = |read: &str, strict_order: bool| {
        let src = format!(
            "{COMPANY_TABLE}
            table 60130 Kept {{ DataPerCompany = false; fields {{ field(1; K; Integer) {{ }} field(2; Stored; Text[50]) {{ }} }} }}
            codeunit 60131 Worker {{ trigger OnRun() begin end; }}
            codeunit 60132 First {{ Subtype = Test; RequiredTestIsolation = Disabled;
                [Test] procedure Reads() var K: Record Kept; begin K.K := 1; {read} K.Insert(); Commit(); end; }}
            codeunit 60133 Between {{ Subtype = Test; RequiredTestIsolation = Disabled;
                [Test] procedure Writes() var K: Record Kept; begin K.K := 2; K.Insert(); Commit(); end; }}
            codeunit 60134 Later {{ Subtype = Test; RequiredTestIsolation = Disabled;
                [Test] procedure Starts() var K: Record Kept; Id: Integer;
                begin K.Get(1); K.Get(2); Commit(); StartSession(Id, Codeunit::Worker, 'My Company'); end; }}"
        );
        let rt = run_on_the_hub(src, strict_order);
        let outcome = |test: &str| rt.results().iter().find(|r| r.test == test).unwrap().outcome.clone();
        assert_eq!(
            (outcome("Reads"), outcome("Writes")),
            (Outcome::Pass, Outcome::Pass),
            "{read}, strict {strict_order}"
        );
        outcome("Starts")
    };
    for strict_order in [false, true] {
        assert_eq!(run("", strict_order), Outcome::Pass, "strict {strict_order}");
        let o = run("K.Stored := ApplicationArea();", strict_order);
        assert!(
            matches!(&o, Outcome::NotRun(r) if r.contains("ApplicationArea() answered an empty text")),
            "strict {strict_order}: {o:?}"
        );
    }
}

// A session in another company asks for its own trigger setup, and the test session goes on with the one an earlier codeunit
// asked for (al-vm `moved_setups.rs`, which has the citations): the test that takes that answer carries the mark of its ask,
// and the answer moves on to the next codeunit. Only the first ask has the mark: it alone finds no switch and computes.
#[test]
fn a_session_in_another_company_leaves_a_moved_trigger_setup_and_its_mark_to_the_test() {
    al_testrun::host::set_companies(al_host::Companies::List(vec![SESSION.into(), OTHER.into()]));
    for (own_write, first, second) in [("Put(2);", true, false), ("", false, true)] {
        let src = format!(
            "{COMPANY_TABLE}
            table 60130 Asked {{ fields {{ field(1; K; Integer) {{ }} }} }}
            table 60131 Ask {{ DataPerCompany = false; fields {{ field(1; K; Integer) {{ }} }} }}
            codeunit 60132 Subs {{
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", GetDatabaseTableTriggerSetup, '', false, false)]
                local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
                var A: Record Ask;
                begin
                    if TableId <> Database::Asked then exit;
                    if A.IsEmpty() then OnDatabaseInsert := Power(1.0000001, 8) < 1;
                    A.K := A.Count() + 1; A.Insert();
                end; }}
            codeunit 60133 Worker {{ trigger OnRun() var R: Record Asked; begin R.K := 50; R.Insert(); end; }}
            codeunit 60134 Writer {{
                procedure Put(K: Integer; Asks: Integer) var R: Record Asked; A: Record Ask;
                begin R.K := K; R.Insert(); if A.Count() <> Asks then Error('%1 asks', A.Count()); Commit(); end; }}
            codeunit 60135 First {{ Subtype = Test; RequiredTestIsolation = Disabled;
                [Test] procedure Asks() var W: Codeunit Writer; begin W.Put(1, 1); end; }}
            codeunit 60136 Later {{ Subtype = Test; RequiredTestIsolation = Disabled;
                [Test] procedure Starts() var A: Record Ask; Id: Integer;
                begin StartSession(Id, Codeunit::Worker, 'My Company'); A.Get(2); {own_write} end;
                [Test] procedure Writes() begin Put(3); end;
                local procedure Put(K: Integer) var W: Codeunit Writer; begin W.Put(K, 2); end; }}
            codeunit 60137 Third {{ Subtype = Test; RequiredTestIsolation = Disabled;
                [Test] procedure MovedOn() var W: Codeunit Writer; begin W.Put(4, 2); end; }}"
        );
        let rt = run_on_the_hub(src, true);
        let marked: Vec<(&str, bool)> = (rt.results().iter())
            .map(|r| {
                assert_eq!(r.outcome, Outcome::Pass, "{own_write}: {}", r.test);
                let marks = format!("{:?}", r.assumptions);
                (r.test.as_str(), marks.contains("PowerWholeExponentProducts"))
            })
            .collect();
        assert_eq!(
            marked,
            [("Asks", true), ("Starts", first), ("Writes", second), ("MovedOn", true)],
            "{own_write}"
        );
    }
}

// The same text inside the session in another company: main does not run that session.
#[test]
fn a_record_error_under_another_language_in_a_session_in_another_company_is_refused() {
    let (o, _) = start_sessions("Commit(); StartSession(Id, Codeunit::German, 'My Company');");
    let why = "in which a record error was built in English under another language";
    assert!(matches!(&o, Outcome::NotRun(r) if r.contains(why)), "{o:?}");
}

// No cell starts a session in a company that Database.CopyCompany made from the company of the test. The test itself cannot
// make the copy, a session it starts can.
#[test]
fn a_copy_of_the_company_of_the_test_takes_no_session() {
    let gone = "C.Get('My Company'); C.Delete(); Commit();";
    let start = "Commit(); StartSession(Id, Codeunit::Worker, 'My Company');";
    let copied = format!("{gone} StartSession(Id, Codeunit::Copying);");
    let (o, _) = start_sessions(&format!("{copied} C.Get('My Company');"));
    assert_eq!(o, Outcome::Pass, "the copy is there");
    for (body, why) in [
        (
            format!("{gone} CopyCompany('{SESSION}', 'My Company'); {start}"),
            "Database.CopyCompany of the session company while a test runs",
        ),
        (
            format!("{copied} {start}"),
            "StartSession under Disabled test isolation: a session in another company (not pinned)",
        ),
    ] {
        let (o, _) = start_sessions(&body);
        assert!(matches!(&o, Outcome::NotRun(r) if r.contains(why)), "{body}: {o:?}");
    }
}

fn refused_as_not_known(o: &Outcome) -> bool {
    matches!(o, Outcome::NotRun(r) if r.contains("decision 5"))
}

// A run not known to be of W1 keeps the refusal: the same sweep of a DE database found rows in 197 tables, not in 22.
// So does a table no sweep of the major saw: 11000 is one of DE alone, 57 came with 29.
#[test]
fn a_table_the_w1_sweep_did_not_see_stays_refused_in_my_company() {
    let (o, _) = read_after("", &base_table(402, ""), "Some Table", Some("28.5"), false);
    assert!(refused_as_not_known(&o), "not W1: {o:?}");
    for (id, bc) in [(11000, "28.5"), (57, "28.5"), (290, "29.0")] {
        let (o, _) = read_in_my_company(&base_table(id, ""), "Some Table", Some(bc));
        assert!(refused_as_not_known(&o), "{id} on {bc}: {o:?}");
    }
    let (o, _) = read_in_my_company(&base_table(57, ""), "Some Table", Some("29.0"));
    assert_eq!(o, Outcome::Pass);
}

// The sweep speaks for the company of the database only: once AL code deleted it, a company that takes the name "My Company"
// keeps the refusal, whatever the sweep found (402 no rows, 1222 rows). A rollback brings the company of the database back.
#[test]
fn a_my_company_that_al_code_deleted_is_not_answered_by_the_sweep() {
    let replaced =
        "C.Name := 'New'; C.Insert(); C.Get('My Company'); C.Delete(); C.Get('New'); C.Rename('My Company');";
    // The key of a text ignores trailing blanks, so these statements delete or rename the row "My Company" too.
    let padded = "C.Name := 'My Company '; C.Delete(); C.Init(); C.Name := 'My Company'; C.Insert();";
    let moved = "C.Name := 'My Company '; C.Rename('Old'); C.Init(); C.Name := 'My Company'; C.Insert();";
    for first in [REMAKE, replaced, padded, moved] {
        for id in [402, 1222] {
            let (o, _) = read_after(first, &base_table(id, ""), "Some Table", Some("28.5"), true);
            assert!(refused_as_not_known(&o), "{id} after {first}: {o:?}");
        }
    }
    let undone = format!("asserterror begin {REMAKE} Error('undone'); end;");
    let (o, marks) = read_after(&undone, &base_table(402, ""), "Some Table", Some("28.5"), true);
    assert_eq!((o, marks), (Outcome::Pass, vec!["other-company-empty-tables"]));
}

// Install code that runs in "My Company" deletes or renames that company through a name with trailing blanks, and a row
// takes the name again: a swept table there stays refused, as for the exact name.
#[test]
fn install_code_of_my_company_that_deletes_it_through_a_blank_leaves_the_sweep_unanswered() {
    for gone in ["C.Delete();", "C.Rename('Old');"] {
        let install = format!(
            "codeunit 60130 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() var C: Record Company; begin
                if CompanyName() <> 'My Company' then exit;
                C.Name := 'My Company '; {gone} C.Init(); C.Name := 'My Company'; C.Insert(); end; }}"
        );
        let table = base_table(402, "");
        let (o, _) = read_installed(&install, "", &table, "Some Table", Some("28.5"), true);
        assert!(refused_as_not_known(&o), "{gone}: {o:?}");
    }
}

/// A table of the app under the id of Base Application that has nothing but a key.
fn base_table(id: u32, properties: &str) -> String {
    format!("table {id} \"Some Table\" {{ {properties} fields {{ field(1; \"Primary Key\"; Code[10]) {{ }} }} }}")
}

// Issue 12177: a normal table of the measured apps that the sweep of "My Company" found without rows on the version of
// the run is empty there, and the pass is marked. Each measured major has its own sweep: table 61 has rows there from 28
// on only, table 244 on 29 only. A table a corpus test pins carries no mark.
#[test]
fn a_table_the_sweep_found_empty_in_my_company_is_empty_there_and_marked() {
    for (bc, id) in [("27.5", 402), ("28.5", 402), ("29.0", 402), ("27.5", 61), ("28.5", 244)] {
        let (o, marks) = read_in_my_company(&base_table(id, ""), "Some Table", Some(bc));
        assert_eq!(
            (o, marks),
            (Outcome::Pass, vec!["other-company-empty-tables"]),
            "{id} on {bc}"
        );
    }
    let pinned = "table 5330 \"CRM Connection Setup\" { fields { field(1; \"Primary Key\"; Code[20]) { } } }";
    let (o, marks) = read_in_my_company(pinned, "CRM Connection Setup", Some("29.0"));
    assert_eq!((o, marks), (Outcome::Pass, vec![]));
}

// A version without a sweep of its own takes the sweep of the nearest measured one at or below it, or of the oldest
// (ADR-046 amendment 13, al-version `resolve`), and the pass is flagged for both. Table 244 has rows on the sweep of 29.0
// only, so 29.1 refuses it and 28.4, which takes the sweep of the 27 series, finds it empty.
#[test]
fn a_version_without_a_sweep_of_my_company_takes_the_nearest_one_and_is_flagged() {
    let both = vec!["other-company-empty-tables", "version-inherits-nearest-measured"];
    for (bc, id) in [("27.4", 402), ("28.4", 244), ("29.1", 402), ("30.0", 402)] {
        let (o, mut marks) = read_in_my_company(&base_table(id, ""), "Some Table", Some(bc));
        marks.sort_unstable();
        assert_eq!((o, marks), (Outcome::Pass, both.clone()), "{bc}");
    }
    for bc in ["29.1", "30.0"] {
        let (o, _) = read_in_my_company(&base_table(244, ""), "Some Table", Some(bc));
        assert!(refused_as_not_known(&o), "{bc}: {o:?}");
    }
    // Another country stays refused on such a version too.
    let (o, _) = read_after("", &base_table(402, ""), "Some Table", Some("29.1"), false);
    assert!(refused_as_not_known(&o), "{o:?}");
}

// What the sweep did not look at, or found with rows, stays refused: a table with rows there, a removed table, and a run
// without a version.
#[test]
fn a_table_the_sweep_did_not_find_empty_in_my_company_stays_refused() {
    for (case, base, bc) in [
        ("rows there", base_table(1222, ""), Some("28.5")),
        ("61 on 28", base_table(61, ""), Some("28.5")),
        ("1222 on 27", base_table(1222, ""), Some("27.5")),
        ("244 on 29", base_table(244, ""), Some("29.0")),
        ("245 on 29", base_table(245, ""), Some("29.0")),
        ("99000765 on 29", base_table(99000765, ""), Some("29.0")),
        ("removed", base_table(402, "ObsoleteState = Removed;"), Some("28.5")),
        ("an id the sweep left out", base_table(50000, ""), Some("28.5")),
        ("the last id of the first gap", base_table(99999, ""), Some("28.5")),
        ("an id of the second gap", base_table(196856, ""), Some("28.5")),
        ("the last id of the second gap", base_table(12586756, ""), Some("28.5")),
        ("no version", base_table(402, ""), None),
    ] {
        let (o, _) = read_in_my_company(&base, "Some Table", bc);
        assert!(
            matches!(&o, Outcome::NotRun(r) if r.contains("decision 5")),
            "{case}: {o:?}"
        );
    }
}

// The same inside install code: per-company install code of the app under test that reads CDS Connection Setup (as Base
// Application's database trigger setup does on every insert) runs in "My Company" too, and its writes there are answered.
#[test]
fn install_code_that_reads_a_pinned_empty_base_table_runs_in_my_company() {
    let main = format!(
        "{COMPANY_TABLE}
        table 60901 Seed {{ fields {{ field(1; K; Code[20]) {{ }} field(2; N; Integer) {{ }} }} }}
        codeunit 60905 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var Cds: Record \"CDS Connection Setup\"; S: Record Seed;
            begin S.K := 'X'; S.N := Cds.Count(); S.Insert(); end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure SeedInMyCompany() var S: Record Seed; begin
                S.ChangeCompany('My Company'); S.Get('X'); if S.N <> 0 then Error('n %1', S.N);
            end; }}"
    );
    let o = outcomes_of_apps(&[(BASE_APP, &[], BASE_TABLES), ("main", &[BASE_APP], &main)]);
    all_pass(&o);
}

/// A database with two companies: `rows` lists the (company, table) pairs that hold rows.
struct TwoCompanies {
    rows: Vec<(&'static str, &'static str)>,
}

impl al_host::testdata::TableProvider for TwoCompanies {
    fn company(&self) -> &str {
        SESSION
    }
    fn source(&self) -> String {
        "two.bak".into()
    }
    fn read(
        &self,
        _: &al_host::testdata::TableRequest,
    ) -> Result<Arc<al_host::testdata::TableRows>, al_host::testdata::TableError> {
        Err(al_host::testdata::TableError::Absent)
    }
    fn companies(&self) -> Vec<String> {
        vec![SESSION.into(), OTHER.into()]
    }
    fn holds_rows_in(&self, company: &str, table: &al_host::testdata::TableRequest) -> Option<bool> {
        Some(self.rows.iter().any(|(c, t)| *c == company && *t == table.name))
    }
}

// ADR-046 amendment 4, with test data: in a declared company other than the session company, a dependency table the
// restored database holds no row of starts empty there (the database is what BC has); a table that holds rows there stays
// refused, since this runtime does not serve another company's rows.
#[test]
fn with_test_data_a_dependency_table_without_rows_in_the_other_company_starts_empty_there() {
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure CdsInMyCompany() var Cds: Record \"CDS Connection Setup\"; begin
                Cds.ChangeCompany('My Company'); if not Cds.IsEmpty() then Error('not empty');
            end;
            [Test] procedure ReportSelectionsInMyCompany() var R: Record \"Report Selections\"; begin
                R.ChangeCompany('My Company'); if R.IsEmpty() then;
            end; }}"
    );
    let data = TwoCompanies {
        rows: vec![(OTHER, "Report Selections")],
    };
    let o = outcomes_with_data(
        &[(BASE_APP, &[], BASE_TABLES), ("main", &[BASE_APP], &main)],
        Some(Arc::new(data)),
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(
        matches!(&o[1].1, Outcome::NotRun(r) if r.contains("My Company") && r.contains("Report Selections")),
        "{o:?}"
    );
}

/// A database whose session company holds one Company Information row.
struct CompanyInfo;

impl al_host::testdata::TableProvider for CompanyInfo {
    fn company(&self) -> &str {
        SESSION
    }
    fn source(&self) -> String {
        "info.bak".into()
    }
    fn read(
        &self,
        t: &al_host::testdata::TableRequest,
    ) -> Result<Arc<al_host::testdata::TableRows>, al_host::testdata::TableError> {
        use al_host::testdata::Cell;
        if t.name != "Company Information" {
            return Err(al_host::testdata::TableError::Absent);
        }
        Ok(Arc::new(al_host::testdata::TableRows {
            columns: vec!["Primary Key".into(), "Name".into()],
            rows: vec![vec![Cell::Text("".into()), Cell::Text("CRONUS Info".into())]],
        }))
    }
    fn companies(&self) -> Vec<String> {
        vec![SESSION.into(), OTHER.into()]
    }
    fn holds_rows_in(&self, company: &str, table: &al_host::testdata::TableRequest) -> Option<bool> {
        Some(company == SESSION && table.name == "Company Information")
    }
}

// al-runner issue 6507 (comment of 2026-10-31, the reporter's repro): install code copies the session company; the copy
// holds the restored database's Company Information row as it is (corpus
// corpus:"LT Y22 Copy Company Tests"/Y22_CopyCompany_CopiesCompanyAndRows), and a test reads and modifies it
// there, as report 357 Copy Company does.
#[test]
fn a_copy_of_the_session_company_holds_its_restored_company_information() {
    let base = "table 79 \"Company Information\" { fields { field(1; \"Primary Key\"; Code[10]) { } field(2; Name; Text[100]) { } } }";
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 50100 \"CC Install\" {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var Company: Record Company; begin
                if CompanyName() = 'Second Co' then exit;
                if not Company.Get('Second Co') then CopyCompany(CompanyName(), 'Second Co');
            end; }}
        codeunit 50101 \"CC Tests\" {{ Subtype = Test;
            [Test] procedure CopyHasCompanyInformation() var Source: Record \"Company Information\"; Copy: Record \"Company Information\"; begin
                Source.Get();
                Copy.ChangeCompany('Second Co');
                Copy.Get();
                if Copy.Name <> Source.Name then Error('source=[%1] copy=[%2]', Source.Name, Copy.Name);
                Copy.Name := 'Second Co'; Copy.Modify();
                Source.Get();
                if Source.Name <> 'CRONUS Info' then Error('source changed: %1', Source.Name);
            end; }}"
    );
    let o = outcomes_with_data(
        &[(BASE_APP, &[], base), ("main", &[BASE_APP], &main)],
        Some(Arc::new(CompanyInfo)),
    );
    all_pass(&o);
}

// al-runner issue 6507: a company AL code makes with Company.Insert holds no Company Information row on BC: the test inserts
// the primary-key row there and copies the company, and the copy holds that row as it is
// (session-system/company/Y22CopyCompany.al:90-94, :132, :154). Copying such a company works under the opt-in as
// without it; a Base Application table with install rows whose content there no test pins stays refused in both companies.
#[test]
fn a_company_made_in_the_run_starts_without_company_information_and_copies() {
    let base = "table 79 \"Company Information\" { fields { field(1; \"Primary Key\"; Code[10]) { } field(2; Name; Text[100]) { } } }
        table 77 \"Report Selections\" { fields { field(1; Usage; Integer) { } field(2; Sequence; Code[10]) { } } }
        codeunit 79 \"Base Install\" { Subtype = Install;
            trigger OnInstallAppPerCompany() var Info: Record \"Company Information\"; R: Record \"Report Selections\"; begin
                if Info.Insert() then; R.Usage := 1; if R.Insert() then;
            end; }";
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 50101 \"CC Tests\" {{ Subtype = Test;
            [Test] procedure MadeCompanyCopies() var Company: Record Company; Info: Record \"Company Information\"; Copy: Record \"Company Information\"; begin
                Company.Init(); Company.Name := 'Made Co'; Company.Insert();
                Info.ChangeCompany('Made Co');
                Info.Init(); Info.Name := 'made'; Info.Insert();
                Commit();
                CopyCompany('Made Co', 'Made Copy');
                Copy.ChangeCompany('Made Copy');
                Copy.Get();
                if Copy.Name <> 'made' then Error('copy=[%1]', Copy.Name);
            end;
            [Test] procedure OtherBaseTableInMadeCompany() var Company: Record Company; R: Record \"Report Selections\"; begin
                if not Company.Get('Made Co 2') then begin Company.Init(); Company.Name := 'Made Co 2'; Company.Insert(); end;
                R.ChangeCompany('Made Co 2'); if R.IsEmpty() then;
            end; }}"
    );
    // Through the corpus runtime: the install baseline marks the tables install code wrote rows to.
    al_testrun::host::set_companies(al_host::Companies::List(vec![SESSION.into(), OTHER.into()]));
    let app = |id: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| (*d).to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    };
    let rt = al_testrun::runtime::CorpusRuntime::run_for_apps(
        vec![app(BASE_APP, &[], base.into()), app("main", &[BASE_APP], main)],
        vec![al_sema::AppKind::Dependency, al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
    );
    let outcome = |name: &str| {
        rt.first_outcome(&al_testrun::CaseId {
            codeunit: 50101,
            name: name.into(),
        })
    };
    assert_eq!(outcome("MadeCompanyCopies"), Outcome::Pass);
    let other = outcome("OtherBaseTableInMadeCompany");
    assert!(
        matches!(&other, Outcome::NotRun(r) if r.contains("Made Co 2") && r.contains("Report Selections")),
        "{other:?}"
    );
}

// A group 1 filter A's install routine set in the other company ends with A's install session, so B's install code that
// reads the table runs (assumption `group-one-filter-forms-other-variable`).
#[test]
fn a_group1_filter_set_in_the_other_company_ends_with_the_install_session() {
    let a = format!(
        "table 60950 Item {{ fields {{ field(1; No; Code[20]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        codeunit 60952 InstA {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item;
            begin if CompanyName() <> '{OTHER}' then exit; I.FilterGroup(1); I.SetRange(Blocked, false); I.FilterGroup(0); end; }}"
    );
    let b = "table 60960 Setup { fields { field(1; K; Code[10]) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item; S: Record Setup; begin if I.IsEmpty() then; if S.Insert() then; end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure InstallRan() var S: Record Setup; begin S.Get(); end; }";
    let o = outcomes_of_apps(&[("a", &[], &a), ("b", &["a"], b)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// Probe n19c in the other company: the per-company install routine writes a shared table there only through a RecordRef,
// then the runner stops it. The roll back takes the row, and the static reach does not name the table: as for a shared table
// the routine names, a test that reads it is not run (decision 6).
#[test]
fn a_shared_table_a_stopped_routine_wrote_through_a_recordref_in_the_other_company_marks_its_reader() {
    let main = format!(
        "{COMPANY_TABLE}
        table 60902 Shared {{ DataPerCompany = false; fields {{ field(1; K; Code[40]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        codeunit 60905 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var R: RecordRef; T: Record Shared temporary;
            begin if CompanyName() <> '{OTHER}' then exit; R.Open(Database::Shared); R.Init(); if R.Insert() then;
                T.FilterGroup(1); T.SetRange(K, 'X'); T.FilterGroup(0); end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure SharedRow() var Sh: Record Shared; begin if Sh.IsEmpty() then Error('no row'); end;
            [Test] procedure NoTable() begin end; }}"
    );
    let o = outcomes_of_apps(&[("main", &[], &main)]);
    // ADR-083 decision 2: the test that reads the shared table runs after the refused install code and names it.
    assert!(
        matches!(&o[0].1, Outcome::Fail(r) if r.starts_with("no row\nran after refused install code (install routine codeunit \"Inst\"")),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

/// The test session inserts a row into the other company's table (ChangeCompany, a statement-form Insert, held back by the insert
/// queue), then a page background task's worker reads the table of its own company: not measured (pages/background-tasks/
/// BgTaskInsertQueue.al inserts into the session company only), refused (al-vm `records/insert_buffer.rs`, al-runner issue 8491).
#[test]
fn a_worker_read_while_the_insert_queue_holds_rows_of_the_other_company_is_refused() {
    let main = format!(
        "{COMPANY_TABLE}
        table 60910 Row {{ fields {{ field(1; No; Code[20]) {{ }} }} keys {{ key(PK; No) {{ Clustered = true; }} }} }}
        table 60911 Host {{ fields {{ field(1; No; Code[20]) {{ }} }} keys {{ key(PK; No) {{ Clustered = true; }} }} }}
        page 60912 HostCard {{ PageType = Card; SourceTable = Host; layout {{ area(Content) {{ field(No; Rec.No) {{ }} }} }} }}
        codeunit 60913 Reader {{ trigger OnRun() var R: Record Row; Res: Dictionary of [Text, Text];
            begin Res.Add('Seen', Format(R.Get('A'))); Page.SetBackgroundTaskResult(Res); end; }}
        codeunit 60914 T {{ Subtype = Test;
            [Test] procedure OtherCompanyRow() var H: TestPage HostCard; R: Record Row; P: Dictionary of [Text, Text];
            begin H.OpenView(); R.ChangeCompany('{OTHER}'); R.No := 'A'; R.Insert();
                H.RunPageBackgroundTask(Codeunit::Reader, P, false); end; }}"
    );
    let o = outcomes_of_apps(&[("main", &[], &main)]);
    assert!(
        matches!(&o[0].1, Outcome::NotRun(r) if r.contains("under another company value")),
        "{o:?}"
    );
}

/// The test session's CountApprox of the session company's table does not send the queue of the other company's rows (al-vm
/// `records/insert_buffer.rs` `note_indirect_read_of_queue`, as `note_insert_buffer` does for the record methods): a worker that
/// reads the other company's table still does not see its queued row (al-runner issue 8491, assumption `bg-task-insert-queue`).
#[test]
fn a_read_of_the_session_company_leaves_the_queue_of_the_other_company() {
    let main = format!(
        "{COMPANY_TABLE}
        table 60910 Row {{ fields {{ field(1; No; Code[20]) {{ }} }} keys {{ key(PK; No) {{ Clustered = true; }} }} }}
        table 60911 Host {{ fields {{ field(1; No; Code[20]) {{ }} }} keys {{ key(PK; No) {{ Clustered = true; }} }} }}
        page 60912 HostCard {{ PageType = Card; SourceTable = Host; layout {{ area(Content) {{ field(No; Rec.No) {{ }} }} }} }}
        codeunit 60913 Reader {{ trigger OnRun() var R: Record Row; Res: Dictionary of [Text, Text];
            begin R.ChangeCompany('{OTHER}'); Res.Add('Seen', Format(R.Get('A'))); Page.SetBackgroundTaskResult(Res); end; }}
        codeunit 60914 T {{ Subtype = Test;
            [Test] procedure OtherCompanyRow() var H: TestPage HostCard; R: Record Row; S: Record Row; P: Dictionary of [Text, Text];
                Res: Dictionary of [Text, Text];
            begin H.OpenView(); R.ChangeCompany('{OTHER}'); R.No := 'A'; R.Insert(); if S.CountApprox() <> 0 then Error('count');
                Res := H.RunPageBackgroundTask(Codeunit::Reader, P, false);
                if Res.Get('Seen') <> 'No' then Error('The worker saw %1.', Res.Get('Seen')); end; }}"
    );
    let o = outcomes_of_apps(&[("main", &[], &main)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

/// A database whose companies each hold one row of table "DC Row": Id 7 in the session company, Id 1 in "My Company".
struct OtherCompanyRow;

impl al_host::testdata::TableProvider for OtherCompanyRow {
    fn company(&self) -> &str {
        SESSION
    }
    fn companies(&self) -> Vec<String> {
        vec![SESSION.into(), OTHER.into()]
    }
    fn known_companies(&self) -> Option<Vec<String>> {
        Some(vec![SESSION.into(), OTHER.into()])
    }
    fn source(&self) -> String {
        "other-row.bak".into()
    }
    fn read(
        &self,
        t: &al_host::testdata::TableRequest,
    ) -> Result<Arc<al_host::testdata::TableRows>, al_host::testdata::TableError> {
        self.read_for_company(SESSION, t)
    }
    fn read_for_company(
        &self,
        company: &str,
        t: &al_host::testdata::TableRequest,
    ) -> Result<Arc<al_host::testdata::TableRows>, al_host::testdata::TableError> {
        let id = match (t.name.as_str(), company) {
            ("DC Row", SESSION) => 7,
            ("DC Row", OTHER) => 1,
            _ => return Err(al_host::testdata::TableError::Absent),
        };
        Ok(Arc::new(al_host::testdata::TableRows {
            columns: vec!["Id".into()],
            rows: vec![vec![al_host::testdata::Cell::Int(id)]],
        }))
    }
}

/// A Base Application with the Company table and table "DC Row", and install code `install` (an install codeunit's body,
/// or nothing).
fn deleting_base(install: &str) -> String {
    format!(
        "{COMPANY_TABLE}
        table 70100 \"DC Row\" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
        {install}"
    )
}

/// An install codeunit that deletes "My Company" with its Company row.
const DELETES_MY_COMPANY: &str = "codeunit 70101 \"DC Installer\" { Subtype = Install;
    trigger OnInstallAppPerDatabase() var Co: Record Company; begin Co.Get('My Company'); Co.Delete(true); end; }";

/// A test codeunit `id` whose tests read "My Company" after the install code deleted it.
fn deleted_company_tests(id: u32) -> String {
    format!(
        "codeunit {id} \"DC Tests {id}\" {{ Subtype = Test;
            [Test] procedure TheDeletedCompanyIsGone() var Co: Record Company; R: Record \"DC Row\"; begin
                if Co.Get('My Company') then Error('the Company row is still there');
                if R.ChangeCompany('My Company') then Error('ChangeCompany answered true');
            end;
            [Test] procedure ACompanyMadeAgainStartsEmpty() var Co: Record Company; R: Record \"DC Row\"; begin
                Co.Name := 'My Company'; Co.Insert();
                if not R.ChangeCompany('My Company') then Error('ChangeCompany answered false');
                if R.Count() <> 0 then Error('count=%1', R.Count());
            end; }}"
    )
}

// Issue 9233: install code deletes a company whose rows the restored database holds. BC: ChangeCompany to it answers false,
// and a company inserted again under its name starts empty (corpus:"Probe Chg Company Rename"/Rename_TakesTheData_AndDeleteDropsIt,
// corpus:"Probe Chg Company Rename"/Rename_TakesTheData_AndDeleteDropsIt, corpus:"Probe Chg Company Delete False"/DeleteWithoutTriggers_OfACompanyWithRows_RemovesTheCompany_AndANewOneStartsEmpty). Every copy of the install baseline a test session starts from gives that answer: the captured one (the
// install thread), the thawed shared one (the other test threads) and the one read back from its bytes (a thread's own
// copy, the baseline cache).
#[test]
fn a_company_install_code_deleted_starts_empty_on_every_baseline_copy() {
    for (copy, o) in on_every_baseline_copy(&deleting_base(DELETES_MY_COMPANY), &deleted_company_tests(70102)) {
        assert_eq!(o.len(), 2, "{copy}: {o:?}");
        for (t, x) in &o {
            assert_eq!(*x, Outcome::Pass, "{copy}: {t}");
        }
    }
}

/// The outcomes of test codeunit `tests` (an app on the Base Application `base`, over [`OtherCompanyRow`]) on each copy
/// of the install baseline a test session starts from: the captured one (the install thread), the thawed shared one (the
/// other test threads) and the one read back from its bytes (a thread's own copy, the baseline cache).
fn on_every_baseline_copy(base: &str, tests: &str) -> Vec<(&'static str, Vec<(String, Outcome)>)> {
    let (engine, l, run, oi) = compiled(
        &[(BASE_APP, &[], base), ("main", &[BASE_APP], tests)],
        Some(Arc::new(OtherCompanyRow)),
        true,
    );
    let captured = run.expect("the install baseline").baseline;
    let thawed = captured.freeze().expect("frozen").thaw(Some(&engine));
    let bytes = captured.to_bytes().expect("bytes");
    let read_back = al_vm::Baseline::from_bytes(&bytes)
        .expect("read back")
        .backed_by(&engine);
    [("captured", &captured), ("thawed", &thawed), ("read back", &read_back)]
        .into_iter()
        .map(|(copy, b)| (copy, al_testrun::runtime::run_codeunit_from(&engine, &l, oi, Some(b))))
        .collect()
}

/// A test codeunit that reads the untouched table "DC Row" in company `company`: fails with its count and first Id.
fn reads_in(company: &str) -> String {
    format!(
        "codeunit 70104 \"DC Renamed Tests\" {{ Subtype = Test;
            [Test] procedure ReadsTheRenamedCompany() var R: Record \"DC Row\"; begin
                if not R.ChangeCompany('{company}') then Error('ChangeCompany answered false');
                if R.FindFirst() then;
                Error('count=%1 id=%2', R.Count(), R.Id);
            end; }}"
    )
}

// Review of PR 9235: install code renames a company. Renaming a company `--companies` selected (one whose restored rows
// the test data holds) is refused (al-vm `Session::refuse_selected_company_rename`), so no copy of the baseline holds that
// company renamed: the install code stops at the Rename, and the test's read of the new name answers the same on every
// copy. The session company outside `--companies` is the suite test `session_company_rename`.
#[test]
fn install_code_that_renames_a_selected_company_answers_alike_on_every_baseline_copy() {
    let install = "codeunit 70101 \"DC Installer\" { Subtype = Install;
        trigger OnInstallAppPerDatabase() var Co: Record Company; begin Co.Get('My Company'); Co.Rename('Renamed Co'); end; }";
    let copies = on_every_baseline_copy(&deleting_base(install), &reads_in("Renamed Co"));
    let captured = format!("{:?}", copies[0].1);
    for (copy, o) in &copies {
        assert_eq!(format!("{o:?}"), captured, "{copy}");
    }
    assert!(captured.contains("ChangeCompany answered false"), "{captured}");
}

// Review of PR 9235: install code copies the session company and renames the copy. The renamed company takes the copy's
// data with it (corpus:"Probe Chg Company Rename"/Rename_TakesTheData_AndDeleteDropsIt), and the copy holds the restored session
// company's rows (corpus:"LT Y22 Copy Company Tests"/Y22_CopyCompany_CopiesCompanyAndRows). A Rename moves the
// name in `Session::full_copies` (al-vm `records/op_inner.rs`), and `restore_baseline` links each full copy to the
// session company's restored rows again, so a copy read back from bytes reads them too.
#[test]
fn install_code_that_renames_a_copy_of_the_session_company_keeps_its_rows_on_every_baseline_copy() {
    let install = "codeunit 70101 \"DC Installer\" { Subtype = Install;
        trigger OnInstallAppPerCompany() var Co: Record Company; begin
            if CompanyName() <> 'CRONUS International Ltd.' then exit;
            CopyCompany(CompanyName(), 'Copy Co'); Commit();
            Co.Get('Copy Co'); Co.Rename('Renamed Copy');
        end; }";
    for (copy, o) in on_every_baseline_copy(&deleting_base(install), &reads_in("Renamed Copy")) {
        assert_eq!(
            o,
            vec![(
                "ReadsTheRenamedCompany".to_string(),
                Outcome::Fail("count=1 id=7".into())
            )],
            "{copy}"
        );
    }
}

// Issue 9233, install code of the app under test, run once for the run (al-testrun `install_once.rs`): each test codeunit's
// session starts from what it left, frozen and thawed, and finds the company it deleted empty when made again
// (corpus:"Probe Chg Company Rename"/Rename_TakesTheData_AndDeleteDropsIt, corpus:"Probe Chg Company Delete False"/DeleteWithoutTriggers_OfACompanyWithRows_RemovesTheCompany_AndANewOneStartsEmpty).
#[test]
fn a_company_install_code_run_once_deleted_starts_empty_in_every_test_codeunit() {
    al_testrun::host::set_companies(al_host::Companies::List(vec![SESSION.into(), OTHER.into()]));
    let main = format!(
        "{DELETES_MY_COMPANY}\n{}\n{}",
        deleted_company_tests(70102),
        deleted_company_tests(70103)
    );
    let app = |id: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| (*d).to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    };
    let rt = al_testrun::runtime::CorpusRuntime::try_run_suites_with(
        vec![app(BASE_APP, &[], deleting_base("")), app("main", &[BASE_APP], main)],
        vec![al_sema::AppKind::Dependency, al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[al_testrun::runtime::SuiteRun::everything()],
        &al_testrun::runtime::RunOptions {
            test_data: Some(al_host::testdata::TestData::new(Arc::new(OtherCompanyRow))),
            ..Default::default()
        },
    )
    .expect("the run starts");
    let got: Vec<(u32, String, Outcome)> = (rt.results().iter())
        .map(|r| (r.codeunit, r.test.clone(), r.outcome.clone()))
        .collect();
    assert_eq!(got.len(), 4, "{got:?}");
    assert!(got.iter().all(|(_, _, o)| *o == Outcome::Pass), "{got:?}");
    assert_eq!(rt.phases.install_runs, 1, "the install code ran once: {got:?}");
}

// Issue 9470 item 2 (owner decision 2026-11-29: refuse): the install session of an app under test raises the Company
// Triggers in every company, and System Application's subscribers raise OnAfterInitialization and OnAfterLogin there
// (corpus PR 1589, IsInstallSessionTests.al:65). Without backup data a dependency app's Company Triggers subscriber runs only
// in the session company (decision 5). A table of the app whose rows in the other company depend on such a subscriber is
// refused there; a row the per-company install code writes on its own keeps main's answer, BC's (record/BfInstallTests.al:125-140).
const EVENTS_MAIN: &str = "table 60901 Seed { fields { field(1; K; Code[20]) { } } }
    table 60902 Shared { DataPerCompany = false; fields { field(1; K; Code[40]) { } } }
    codeunit 60905 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var S: Record Seed; Sh: Record Shared;
        begin S.K := 'X'; S.Insert(); if S.Get('X') then; Sh.K := CompanyName(); Sh.Insert(); end; }
    codeunit 60102 T { Subtype = Test;
        [Test] procedure InstallCodeRanToItsEndInEachCompany() var Sh: Record Shared; begin if Sh.Count() <> 2 then Error('rows %1', Sh.Count()); end;
        [Test] procedure SeedInTheSessionCompany() var S: Record Seed; begin S.Get('X'); end;
        [Test] procedure SeedInTheOtherCompany() var S: Record Seed; begin S.ChangeCompany('My Company'); S.Get('X'); end; }";

/// [`EVENTS_MAIN`] whose install code writes `Seed` from what the dependency app's SingleInstance codeunit `DepFlag` holds.
fn events_main_reading_dep_flag() -> String {
    EVENTS_MAIN.replace(
        "begin S.K := 'X';",
        "F: Codeunit DepFlag; begin S.K := 'X'; if F.IsSet() then S.K := 'Y';",
    )
}

#[test]
fn install_rows_in_the_other_company_stay_answered_when_the_dependency_subscriber_reaches_none_of_them() {
    let dep = "codeunit 60801 DepSubs {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
        local procedure OnOpen() begin end; }";
    let main = format!("{COMPANY_TABLE}\n{EVENTS_MAIN}");
    all_pass(&outcomes_of_apps(&[("dep", &[], dep), ("main", &["dep"], &main)]));
}

#[test]
fn install_rows_in_the_other_company_are_refused_when_the_install_code_shares_a_single_instance_with_the_subscriber() {
    let dep = "codeunit 60802 DepFlag { SingleInstance = true; var Flag: Boolean;
            procedure Set() begin Flag := true; end; procedure IsSet(): Boolean begin exit(Flag); end; }
        codeunit 60801 DepSubs {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
        local procedure OnOpen() var F: Codeunit DepFlag; begin F.Set(); end; }";
    let main = format!("{COMPANY_TABLE}\n{}", events_main_reading_dep_flag());
    let o = outcomes_of_apps(&[("dep", &[], dep), ("main", &["dep"], &main)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(
        matches!(&o[2].1, Outcome::NotRun(r) if r.contains("My Company") && r.contains("IsInstallSessionTests.al:65")),
        "{o:?}"
    );
}

#[test]
fn install_rows_in_the_other_company_stay_answered_without_a_dependency_company_open_subscriber() {
    let main = format!("{COMPANY_TABLE}\n{EVENTS_MAIN}");
    let o = outcomes_of_apps(&[
        (
            "dep",
            &[],
            "table 60800 DepSetup { fields { field(1; K; Code[10]) { } } }",
        ),
        ("main", &["dep"], &main),
    ]);
    all_pass(&o);
}

// The OnAfterLogin subscribers System Application raises from its Company Triggers subscriber run in the other company too:
// the install session raises OnAfterInitialization and OnAfterLogin in every company (IsInstallSessionTests.al:65, :89, :98),
// so a table the app's own OnAfterLogin subscriber writes holds that row there (flagged `install-company-triggers-all-apps`).
#[test]
fn a_table_an_own_login_subscriber_writes_is_answered_in_the_other_company() {
    let dep = "codeunit 150 \"System Initialization\" {
            [IntegrationEvent(false, false)] procedure OnAfterLogin() begin end; }
        codeunit 60801 DepSubs {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
        local procedure OnOpen() var S: Codeunit \"System Initialization\"; begin S.OnAfterLogin(); end; }";
    let main = format!(
        "{COMPANY_TABLE}\n{}
        table 60903 LoginRow {{ fields {{ field(1; K; Code[20]) {{ }} }} }}
        codeunit 60906 OwnLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure OnLogin() var L: Record LoginRow; begin if not L.Get('L') then begin L.K := 'L'; L.Insert(); end; end; }}",
        EVENTS_MAIN.replace(
            "codeunit 60102 T { Subtype = Test;",
            "codeunit 60102 T { Subtype = Test;
        [Test] procedure LoginRowInTheOtherCompany() var L: Record LoginRow; begin L.ChangeCompany('My Company'); if not L.Get('L') then Error('no login row'); end;"
        )
    );
    let o = outcomes_of_apps(&[("dep", &[], dep), ("main", &["dep"], &main)]);
    assert!(
        o.iter()
            .any(|(n, x)| n.contains("LoginRowInTheOtherCompany") && *x == Outcome::Pass),
        "{o:?}"
    );
    assert!(
        o.iter()
            .any(|(n, x)| n.contains("SeedInTheOtherCompany") && *x == Outcome::Pass),
        "{o:?}"
    );
}

// Review of PR 9620, round 1, H1: on a selected backup, a Microsoft dependency app's per-company install code keeps main's
// run when another Microsoft app with no dependency path to it subscribes to OnCompanyOpen (its install order against the
// installing app is not known): the subscriber is left out there, as on main.
#[test]
fn a_microsoft_install_on_a_backup_keeps_mains_run_beside_an_unrelated_microsofts_company_open_subscriber() {
    let base = r#"
        table 60800 DepSetup { fields { field(1; K; Code[20]) { } field(2; Company; Text[30]) { } } keys { key(PK; K) { } } }
        codeunit 60905 Installer { Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record DepSetup; begin
                S.K := 'COMPANY'; S.Company := CompanyName(); S.Insert();
            end; }
        codeunit 2 "Company-Initialize" { trigger OnRun() begin end; }"#;
    let other = r#"
        table 60810 Opened { fields { field(1; K; Code[30]) { } } keys { key(PK; K) { } } }
        codeunit 60906 CompanyOpenSubscriber {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
            local procedure OpenCompany() var S: Record Opened; begin
                if not S.Get('OPEN') then begin S.K := 'OPEN'; S.Insert(); end;
            end; }"#;
    let main = format!(
        "{COMPANY_TABLE}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure InstallRowInEachSelectedCompany() var S: Record DepSetup; begin
                if not S.Get('COMPANY') then Error('session install missing');
                S.ChangeCompany('My Company');
                if not S.Get('COMPANY') then Error('other install missing');
            end; }}"
    );
    let o = outcomes_with_baseline(
        &[
            (BASE_APP, &[], base),
            ("dep", &[], other),
            ("main", &[BASE_APP, "dep"], &main),
        ],
        Some(Arc::new(SelectedBackup)),
        true,
    );
    all_pass(&o);
}

// Review of PR 9620, round 2, H1: reliance is worked out per write. A constant row the install code writes beside a read of
// the dependency's SingleInstance flag depends on it in neither control flow nor value: it keeps main's answer, BC's
// (record/BfInstallTests.al:125-140). A row after `if F.IsSet() then exit;` depends on the flag and stays refused.
const FLAG_DEP: &str = "codeunit 60802 DepFlag { SingleInstance = true; var Flag: Boolean;
        procedure Set() begin Flag := true; end; procedure IsSet(): Boolean begin exit(Flag); end; }
    codeunit 60801 DepSubs {
    [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen() var F: Codeunit DepFlag; begin F.Set(); end; }";

/// An app whose per-company install code runs `body` (with `Fl: Record Flagged; C: Record Constant; F: Codeunit DepFlag`),
/// and a test that reads the constant row 'X' in the other company.
fn constant_row_app(body: &str) -> String {
    format!(
        "{COMPANY_TABLE}
        table 60911 Flagged {{ fields {{ field(1; K; Code[20]) {{ }} }} }}
        table 60912 Constant {{ fields {{ field(1; K; Code[20]) {{ }} }} }}
        codeunit 60913 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var Fl: Record Flagged; C: Record Constant; F: Codeunit DepFlag;
            begin {body} end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure ConstantInTheOtherCompany() var C: Record Constant; begin C.ChangeCompany('My Company'); C.Get('X'); end; }}"
    )
}

#[test]
fn a_constant_row_beside_a_read_of_the_dependency_flag_keeps_mains_answer_in_the_other_company() {
    let main =
        constant_row_app("Fl.K := 'NOT SET'; if F.IsSet() then Fl.K := 'SET'; Fl.Insert(); C.K := 'X'; C.Insert();");
    let o = outcomes_of_apps(&[("dep", &[], FLAG_DEP), ("main", &["dep"], &main)]);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

#[test]
fn a_row_after_an_exit_on_the_dependency_flag_is_refused_in_the_other_company() {
    let main = constant_row_app("if F.IsSet() then exit; C.K := 'X'; C.Insert();");
    let o = outcomes_of_apps(&[("dep", &[], FLAG_DEP), ("main", &["dep"], &main)]);
    assert!(
        matches!(&o[0].1, Outcome::NotRun(r) if r.contains("Constant in company My Company")),
        "{o:?}"
    );
}

// A report column whose source call raises an error on a record of another company is refused; the same call on the session
// company's record is wrapped (ColumnSourceErrors.al, corpus PR 2404, and `report-column-source-error`: no cell measures
// a record moved to another company, so the error keeps main's refusal). The neighbor apps cannot declare a second company.
#[test]
fn a_column_error_on_a_record_of_another_company_is_refused() {
    let src = COMPANY_TABLE.to_string() + "
        table 60810 ColRow { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } }
        report 60811 ColRep { UseRequestPage = false;
            dataset { dataitem(Row; ColRow) { column(Id; Row.Id) { } column(Fail; Take(Row.Id)) { } } }
            var Mode: Integer;
            procedure SetMode(NewMode: Integer) begin Mode := NewMode; end;
            procedure Take(I: Integer): Text var Other: Record ColRow; begin
                if Mode = 1 then Other.ChangeCompany('My Company');
                Other.Get(999); exit('x'); end; }
        codeunit 60812 T { Subtype = Test;
            [Test] procedure SessionCompany() var R: Record ColRow; Rep: Report ColRep; O: OutStream; begin
                R.Id := 1; R.Insert(); R.Data.CreateOutStream(O); Rep.SetMode(0);
                asserterror Rep.SaveAs('', ReportFormat::Xml, O);
                if StrPos(GetLastErrorText(), 'The SourceExpr for report control') <> 1 then Error('%1', GetLastErrorText()); end;
            [Test] procedure OtherCompany() var R: Record ColRow; Rep: Report ColRep; O: OutStream; begin
                R.Id := 1; R.Insert(); R.Data.CreateOutStream(O); Rep.SetMode(1);
                Rep.SaveAs('', ReportFormat::Xml, O); end; }";
    let o = outcomes(&src);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(matches!(&o[1].1, Outcome::NotRun(_)), "{o:?}");
}

// An unhandled Message, Confirm or StrMenu in a column's source call, and an error a handler raises, keep main's refusal: the
// runner's errors `MissingUIHandler` and `TestWrapped:<code>` are not in `WRAPPED_CODES` (`reports/column_source_error.rs`), no cell
// measures them in a procedure of the report, of a table or of a codeunit.
#[test]
fn an_unhandled_dialog_or_a_handler_error_in_a_column_source_call_is_refused() {
    let src = "
        table 60820 UiRow { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } }
        report 60821 UiRep { UseRequestPage = false;
            dataset { dataitem(Row; UiRow) { column(Id; Row.Id) { } column(Ui; Take(Row.Id)) { } } }
            var Mode: Integer;
            procedure SetMode(NewMode: Integer) begin Mode := NewMode; end;
            procedure Take(I: Integer): Text begin
                if Mode = 1 then Message('m');
                if Mode = 2 then if Confirm('q') then;
                if Mode = 3 then if StrMenu('a,b') = 0 then;
                exit('x'); end; }
        codeunit 60822 T { Subtype = Test;
            [Test] procedure Plain() begin Save(1); end;
            [Test] procedure ConfirmNoHandler() begin Save(2); end;
            [Test] procedure StrMenuNoHandler() begin Save(3); end;
            [Test] [HandlerFunctions('RaisingHandler')] procedure HandlerRaises() begin Save(1); end;
            [MessageHandler] procedure RaisingHandler(Msg: Text) begin Error('handler'); end;
            local procedure Save(Mode: Integer) var R: Record UiRow; Rep: Report UiRep; O: OutStream; begin
                R.Id := 1; R.Insert(); R.Data.CreateOutStream(O); Rep.SetMode(Mode);
                Rep.SaveAs('', ReportFormat::Xml, O); end; }";
    let o = outcomes(src);
    for (name, x) in &o {
        assert!(matches!(x, Outcome::NotRun(_)), "{name}: {o:?}");
    }
}
