//! Per-database install code that reads a named company (al-vm `records::no_company`): a table of a Microsoft app refuses,
//! because BC's company holds rows there from before the install that the runtime does not have (Accounting Period 36 rows,
//! corpus:"LT Company Information Values"/QG_AccountingPeriod_CorpusRows; No. Series 118 or 119,
//! corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder). A table that a dependency app's install code filled is
//! read (assumption install-named-company-reads, corpus pull request 2729, the "NCI Dep" cells).

use al_sema::AppKind;
use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

const BASE: &str = r#"
table 2000000006 Company { DataPerCompany = false;
    fields { field(1; Name; Text[30]) { } field(2; "Evaluation Company"; Boolean) { } field(3; "Display Name"; Text[250]) { } field(8000; Id; Guid) { } }
    keys { key(PK; Name) { } } }
table 50 "Accounting Period" { fields { field(1; "Starting Date"; Date) { } } keys { key(PK; "Starting Date") { } } }
table 308 "No. Series" { fields { field(1; "Code"; Code[20]) { } } keys { key(PK; "Code") { } } }
"#;

const PARTNER: &str = r#"
table 50200 "Dep Rows" { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { } } }
codeunit 50201 "Dep Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var R: Record "Dep Rows"; begin R.K := 'A'; R.Insert(); R.K := 'B'; R.Insert(); end;
}
"#;

const MAIN: &str = r#"
table 50300 "Session Company" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; K) { } } }
table 50301 "Periods Log" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
table 50302 "Series Log" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
table 50303 "Dep Log" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
codeunit 50310 "Company Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var S: Record "Session Company"; C: Record Company; begin
        S.Name := CopyStr(CompanyName(), 1, 30); S.Insert(); if not C.Get(S.Name) then begin C.Name := S.Name; C.Insert(); end; end;
}
codeunit 50311 "Periods Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; P: Record "Accounting Period"; L: Record "Periods Log"; begin
        S.Get(0); P.ChangeCompany(S.Name); L.Rows := P.Count(); L.Insert(); end;
}
codeunit 50312 "Series Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; R: RecordRef; L: Record "Series Log"; begin
        S.Get(0); R.Open(Database::"No. Series", false, S.Name); if R.FindFirst() then L.Rows := 1; L.Insert(); end;
}
codeunit 50313 "Dep Log Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; R: Record "Dep Rows"; L: Record "Dep Log"; begin
        S.Get(0); R.ChangeCompany(S.Name); L.Rows := R.Count(); L.Insert(); end;
}
table 50304 "Head" { fields { field(1; K; Code[10]) { }
    field(2; "Has Period"; Boolean) { FieldClass = FlowField; CalcFormula = exist("Accounting Period"); }
    field(3; "Series Count"; Integer) { FieldClass = FlowField; CalcFormula = count("No. Series"); }
    field(4; Until; Date) { }
    field(5; Periods; Integer) { FieldClass = FlowField; CalcFormula = count("Accounting Period" where("Starting Date" = field(Until))); } } keys { key(PK; K) { } } }
table 50305 "Head Log 1" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
table 50306 "Head Log 2" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
table 50307 "Head Log 3" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
table 50308 "Head Log 4" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
table 50309 "Head Log 5" { DataPerCompany = false; fields { field(1; K; Integer) { } field(2; Rows; Integer) { } } keys { key(PK; K) { } } }
codeunit 50314 "Head Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var H: Record "Head"; begin H.K := 'A'; H.Insert(); end;
}
codeunit 50315 "Filter Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; H: Record "Head"; L: Record "Head Log 1"; begin
        S.Get(0); H.ChangeCompany(S.Name); H.SetRange("Has Period", true); L.K := 1; L.Rows := H.Count(); L.Insert(); end;
}
codeunit 50316 "Auto Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; H: Record "Head"; L: Record "Head Log 2"; begin
        S.Get(0); H.ChangeCompany(S.Name); H.SetAutoCalcFields("Series Count"); if H.FindSet() then L.Rows := H."Series Count"; L.K := 2; L.Insert(); end;
}
codeunit 50317 "Calc Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; H: Record "Head"; L: Record "Head Log 3"; begin
        S.Get(0); H.ChangeCompany(S.Name); H.CalcFields("Has Period"); if H."Has Period" then L.Rows := 1; L.K := 3; L.Insert(); end;
}
codeunit 50318 "Sort Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; H: Record "Head"; L: Record "Head Log 4"; begin
        S.Get(0); H.ChangeCompany(S.Name); H.SetCurrentKey(Periods); H.FindFirst(); L.K := 4; L.Insert(); end;
}
codeunit 50319 "Sorted Walk Install"
{
    Subtype = Install;
    trigger OnInstallAppPerDatabase() var S: Record "Session Company"; H: Record "Head"; L: Record "Head Log 5"; begin
        S.Get(0); H.ChangeCompany(S.Name); H.SetCurrentKey(Periods); if H.FindSet() then L.K := 5; L.Insert(); end;
}
codeunit 50320 "Log Tests"
{
    Subtype = Test;
    [Test] procedure AccountingPeriods() var L: Record "Periods Log"; begin L.Get(0); if L.Rows <> 36 then Error('rows %1', L.Rows); end;
    [Test] procedure NoSeries() var L: Record "Series Log"; begin L.Get(0); if L.Rows <> 1 then Error('rows %1', L.Rows); end;
    [Test] procedure FlowFieldFilter() var L: Record "Head Log 1"; begin L.Get(1); if L.Rows <> 1 then Error('rows %1', L.Rows); end;
    [Test] procedure FlowFieldAuto() var L: Record "Head Log 2"; begin L.Get(2); if L.Rows = 0 then Error('rows %1', L.Rows); end;
    [Test] procedure FlowFieldCalc() var L: Record "Head Log 3"; begin L.Get(3); if L.Rows <> 1 then Error('rows %1', L.Rows); end;
    [Test] procedure FlowFieldSort() var L: Record "Head Log 4"; begin L.Get(4); end;
    [Test] procedure FlowFieldSortedWalk() var L: Record "Head Log 5"; begin L.Get(5); end;
    [Test] procedure DependencyRows() var L: Record "Dep Log"; begin L.Get(0); if L.Rows <> 2 then Error('rows %1', L.Rows); end;
}
"#;

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    }
}

#[test]
fn a_named_company_is_read_in_a_partner_table_and_refused_in_a_microsoft_table() {
    let manifest = |p: &str| Manifest {
        publisher: p.into(),
        version: "1.0.0.0".into(),
        ..Default::default()
    };
    let rt = CorpusRuntime::try_run_suites_with(
        vec![
            app("main", &["base", "partner"], MAIN),
            app("base", &[], BASE),
            app("partner", &[], PARTNER),
        ],
        vec![AppKind::Workspace, AppKind::Dependency, AppKind::Dependency],
        &[manifest("Me"), manifest("Microsoft"), manifest("Partner")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("runs");
    let outcome = |name: &str| {
        rt.first_outcome(&CaseId {
            codeunit: 50320,
            name: name.into(),
        })
    };
    // The refused install routine wrote no log row; the test names the routine and why it stopped.
    // A FlowField reads its source table in the same company, whatever read of the row calculates it.
    for (name, routine, read) in [
        ("AccountingPeriods", "Periods Install", "Count"),
        ("NoSeries", "Series Install", "FindFirst"),
        ("FlowFieldFilter", "Filter Install", "a FlowField"),
        ("FlowFieldAuto", "Auto Install", "a FlowField"),
        ("FlowFieldCalc", "Calc Install", "a FlowField"),
        ("FlowFieldSort", "Sort Install", "a FlowField"),
        ("FlowFieldSortedWalk", "Sorted Walk Install", "a FlowField"),
    ] {
        let o = outcome(name);
        let why = format!("\"{routine}\".OnInstallAppPerDatabase could not run: {read} on the Microsoft table");
        assert!(
            matches!(&o, Outcome::Fail(text) if text.contains(&why)),
            "{name}: {o:?}"
        );
    }
    let o = outcome("DependencyRows");
    assert!(matches!(o, Outcome::Pass), "{o:?}");
    assert!(
        rt.phases
            .baseline_assumptions
            .iter()
            .any(|a| a == "install-named-company-reads")
    );
}
