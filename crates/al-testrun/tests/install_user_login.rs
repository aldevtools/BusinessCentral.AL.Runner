//! The install session's read of System Application's User Login in a declared company other than the session company
//! (al-vm `companies.rs`, `install_reads_user_login`). Only "My Company" of the corpus CI database is answered, and only
//! the read (assumption `install-user-login-other-company`; install-upgrade/IsInstallSessionTests.al:93 measures that
//! the answer does not change). A third declared company and a write keep ADR-046 decision 5's refusal. The company list
//! is a setting of the process (`al_testrun::host::set_companies`), and this one differs from `companies_opt_in`'s, so
//! these tests have a binary of their own, and every test in it declares the same list.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_vm::Engine;

const COMPANIES: [&str; 3] = ["CRONUS International Ltd.", "My Company", "Third Company"];

const SYSTEM_APP: &str = al_ir::SYSTEM_APPLICATION_APP_ID;

const USER_LOGIN: &str =
    "table 9008 \"User Login\" { fields { field(1; \"User SID\"; Guid) { } field(2; N; Integer) { } } }";

const COMPANY_TABLE: &str = "table 2000000006 Company { DataPerCompany = false;
  fields { field(1; Name; Text[30]) { } field(2; \"Evaluation Company\"; Boolean) { } field(3; \"Display Name\"; Text[250]) { } field(8000; Id; Guid) { } } }";

/// The outcomes of the test codeunit of an app under test whose per-company install code runs `install` in the company
/// `in_company` only, over System Application's User Login.
fn outcomes(in_company: &str, install: &str) -> Vec<(String, Outcome)> {
    al_testrun::host::set_companies(al_host::Companies::List(
        COMPANIES.iter().map(|c| (*c).into()).collect(),
    ));
    let main = format!(
        "{COMPANY_TABLE}
        table 60901 Seen {{ DataPerCompany = false; fields {{ field(1; Company; Text[30]) {{ }} field(2; N; Integer) {{ }} }} }}
        codeunit 60905 Inst {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var U: Record \"User Login\"; RR: RecordRef; S: Record Seen;
            begin if CompanyName() <> '{in_company}' then exit; {install} S.Company := CompanyName(); S.Insert(); end; }}
        codeunit 60102 T {{ Subtype = Test;
            [Test] procedure Seen() var S: Record Seen; begin S.Get('{in_company}'); end; }}"
    );
    let apps = [
        (SYSTEM_APP, &[][..], USER_LOGIN),
        ("main", &[SYSTEM_APP][..], main.as_str()),
    ];
    let (ws, l) = al_sema::lower::compile_apps_with(
        apps.iter()
            .map(|(id, deps, src)| AppSource {
                id: (*id).into(),
                name: (*id).into(),
                dependencies: deps.iter().map(|d| (*d).to_string()).collect(),
                files: vec![(format!("{id}.al"), (*src).into())],
            })
            .collect(),
        vec![al_sema::AppKind::Dependency, al_sema::AppKind::Workspace],
        &Default::default(),
        None,
        Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = Engine::new(l.program.clone(), blocked);
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name.eq_ignore_ascii_case("T"))
        .expect("the test codeunit");
    al_testrun::runtime::run_codeunit_from(&engine, &l, oi, None)
}

fn refused_by_decision_5(o: &[(String, Outcome)], company: &str) -> bool {
    matches!(&o[0].1, Outcome::NotRun(r) if r.contains(company) && r.contains("decision 5"))
}

#[test]
fn the_read_in_my_company_is_answered() {
    let o = outcomes("My Company", "if U.FindFirst() then Error('row');");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

#[test]
fn the_read_in_a_third_company_is_refused() {
    let o = outcomes("Third Company", "if U.FindFirst() then;");
    assert!(refused_by_decision_5(&o, "Third Company"), "{o:?}");
}

#[test]
fn a_write_in_my_company_is_refused() {
    let o = outcomes("My Company", "U.\"User SID\" := CreateGuid(); U.Insert();");
    assert!(refused_by_decision_5(&o, "My Company"), "{o:?}");
}

#[test]
fn a_recordref_write_in_my_company_is_refused() {
    let o = outcomes(
        "My Company",
        "U.\"User SID\" := CreateGuid(); RR.GetTable(U); RR.Insert();",
    );
    assert!(refused_by_decision_5(&o, "My Company"), "{o:?}");
}
