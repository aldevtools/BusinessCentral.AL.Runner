//! The stamps of rows that several install routines of one app wrote (ADR-046 amendment 11): the two reads that stay
//! refused, and the read that carries the assumption the order of the routines rests on.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

fn runtime(src: &str) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
}

fn run(src: &str, test: &str) -> Outcome {
    runtime(src).first_outcome(&CaseId {
        codeunit: 50592,
        name: test.into(),
    })
}

const TABLE: &str = r#"
table 50590 "IRS Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Touched; Integer) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}
"#;

const TWO_ROUTINES: &str = r#"
codeunit 50590 "IRS Install" { Subtype = Install; trigger OnInstallAppPerCompany() var R: Record "IRS Row"; begin R.Code := 'A'; R.Insert(); end; }
codeunit 50591 "IRS Install 2" { Subtype = Install; trigger OnInstallAppPerCompany() var R: Record "IRS Row"; begin R.Code := 'B'; R.Insert(); end; }
codeunit 50592 "IRS Test"
{
    Subtype = Test;
    [Test]
    procedure ReadsTheRowVersion()
    var R: Record "IRS Row";
    begin
        R.Get('A');
        if R.SystemRowVersion = 0 then Error('none');
    end;
}
"#;

#[test]
fn the_row_version_of_an_install_row_stays_refused() {
    let o = run(&format!("{TABLE}{TWO_ROUTINES}"), "ReadsTheRowVersion");
    let text = format!("{o:?}");
    assert!(
        text.contains("SystemRowVersion") && text.contains("insert buffer"),
        "{text}"
    );
}

/// A trigger spelled another way and an install subscriber of the same codeunit: their order is not measured.
const UNKNOWN_ORDER: &str = r#"
codeunit 50590 "IRS Install"
{
    Subtype = Install;
    trigger ONINSTALLAPPPERCOMPANY() var R: Record "IRS Row"; begin R.Code := 'A'; R.Insert(); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure OnInstallEvent()
    var R: Record "IRS Row";
    begin
        R.Code := 'B';
        R.Insert();
    end;
}
codeunit 50592 "IRS Test"
{
    Subtype = Test;
    [Test]
    procedure ReadsTheTimeStamp()
    var R: Record "IRS Row";
    begin
        R.Get('A');
        if R.SystemCreatedAt = 0DT then Error('none');
    end;
}
"#;

#[test]
fn the_time_stamps_stay_refused_where_the_order_of_two_routines_is_not_measured() {
    let o = run(&format!("{TABLE}{UNKNOWN_ORDER}"), "ReadsTheTimeStamp");
    let text = format!("{o:?}");
    assert!(
        text.contains("SystemCreatedAt") && text.contains("not measured"),
        "{text}"
    );
}

/// Two install codeunits with ids above the probed range: their order rests on `install-order-ids-above-probed-range`.
const ASSUMED_ORDER: &str = r#"
codeunit 100590 "IRS Install" { Subtype = Install; trigger OnInstallAppPerCompany() var R: Record "IRS Row"; begin R.Code := 'A'; R.Insert(); end; }
codeunit 100591 "IRS Install 2" { Subtype = Install; trigger OnInstallAppPerCompany() var R: Record "IRS Row"; begin R.Code := 'B'; R.Insert(); end; }
codeunit 50592 "IRS Test"
{
    Subtype = Test;
    [Test]
    procedure ReadsTheTimeStamps()
    var A: Record "IRS Row"; B: Record "IRS Row";
    begin
        A.Get('A');
        B.Get('B');
        if A.SystemCreatedAt >= B.SystemCreatedAt then Error('created %1 and %2', A.SystemCreatedAt, B.SystemCreatedAt);
        if A.SystemModifiedAt >= B.SystemModifiedAt then Error('modified %1 and %2', A.SystemModifiedAt, B.SystemModifiedAt);
    end;
}
"#;

#[test]
fn the_time_stamps_carry_the_assumption_the_order_of_two_routines_rests_on() {
    let rt = runtime(&format!("{TABLE}{ASSUMED_ORDER}"));
    let result = &rt.results()[0];
    assert_eq!(result.outcome, Outcome::Pass);
    for a in [
        Assumption::InstallOrderIdsAboveProbedRange,
        Assumption::InstallStampsAtTheStatement,
    ] {
        assert!(result.assumptions.contains(&a), "{a:?} in {:?}", result.assumptions);
    }
}
