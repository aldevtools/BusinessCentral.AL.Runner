//! Execute on a report that declares `InherentPermissions = X`, under lowered permissions (assumption
//! `report-inherent-permissions-execute`, corpus PR 2075, `corpus-pr2075:"LT RI Report Execute"`): `Report.Run(Id)`,
//! `Report.RunModal(Id)` and `Report.SaveAs(Id, '', Xml, OutStream)` of a report with an RDLC layout and a dataset run under
//! one assigned set that grants no Execute; every other start of such a report is refused, because BC's answer there is not
//! measured. A report without the property keeps the denial (corpus:"LT Y24 Perm Execute" tdonly_report_run).

use super::permission_writes::run_main;
use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions};

const MAIN: &str = r#"
table 51600 "RX Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 51601 "RX Log"
{
    fields { field(1; Name; Text[50]) { } }
    keys { key(PK; Name) { Clustered = true; } }
}

permissionset 51600 "RX A" { Assignable = true; Permissions = tabledata "RX Row" = RIMD, tabledata "RX Log" = RIMD; }
permissionset 51601 "RX A2" { Assignable = true; Permissions = tabledata "RX Row" = R; }
permissionset 51602 "RX C" { Assignable = true; Permissions = tabledata "RX Row" = RIMD, tabledata "RX Log" = RIMD, report * = X, codeunit * = X; }

report 51610 "RX Plain"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'plain'; Log.Insert(); end;
}

report 51611 "RX X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'x'; Log.Insert(); end;
}

report 51612 "RX Entitlements"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentEntitlements = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'e'; Log.Insert(); end;
}

report 51613 "RX Processing Only X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'po'; Log.Insert(); end;
}

report 51614 "RX Request Page X"
{
    UseRequestPage = true;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'rp'; Log.Insert(); end;
}

report 51615 "RX Lower X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = x;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'lx'; Log.Insert(); end;
}

report 51616 "RX RX"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = RX;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'rx'; Log.Insert(); end;
}

report 51617 "RX R"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = R;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'r'; Log.Insert(); end;
}

report 51618 "RX Bare X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
}

report 51619 "RX Empty X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'empty'; Log.Insert(); end;
}

report 51621 "RX Ext Base X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; "RX Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rx.rdlc'; } }
    trigger OnPreReport() var Log: Record "RX Log"; begin Log.Name := 'ext'; Log.Insert(); end;
}

reportextension 51622 "RX Ext" extends "RX Ext Base X"
{
    dataset { add(Row) { column(IdAgain; Id) { } } }
}

codeunit 51620 "RX Cell"
{
    // Starts the cell's report from a codeunit of its own, as the probe does: the caller of the report is this code. The
    // session stays lowered at the end: a test may end so.
    var
        Mock: Codeunit "Permissions Mock";
        Row: Record "RX Row" temporary;
        OutS: OutStream;
        SaveResult: Boolean;

    procedure Saved(): Boolean
    begin
        exit(SaveResult);
    end;

    procedure Lowered(Role: Code[20]; Other: Code[20]; Which: Integer)
    var
        Seeded: Record "RX Row";
        Log: Record "RX Log";
    begin
        Seeded.DeleteAll();
        Log.DeleteAll();
        Seeded.Id := 1;
        Seeded.Insert();
        Commit();
        Row.Data.CreateOutStream(OutS);
        Mock.Start();
        if Other = '' then
            Mock.SetExactPermissionSet(Role)
        else begin
            Mock.SetExactPermissionSet(Role);
            Mock.Assign(Other);
        end;
        Op(Which);
    end;

    procedure Rows(): Integer
    var
        Log: Record "RX Log";
    begin
        exit(Log.Count());
    end;

    local procedure Op(Which: Integer)
    var
        Result: Boolean;
        RunReport: Report "RX X";
        SaveReport: Report "RX X";
        BareReport: Report "RX Bare X";
    begin
        case Which of
            1:
                Report.Run(Report::"RX X");
            2:
                Report.RunModal(Report::"RX X");
            3:
                begin
                    Result := Report.SaveAs(Report::"RX X", '', ReportFormat::Xml, OutS);
                    SaveResult := Result;
                end;
            4:
                Report.Run(Report::"RX Plain");
            5:
                Report.Run(Report::"RX Entitlements");
            6:
                Report.Run(Report::"RX X", false);
            7:
                Report.Execute(Report::"RX X", '');
            8:
                begin
                    RunReport.UseRequestPage(false);
                    RunReport.Run();
                end;
            9:
                Report.Run(Report::"RX Processing Only X");
            10:
                Report.Run(Report::"RX Request Page X");
            11:
                Report.SaveAs(Report::"RX X", '', ReportFormat::Xml, OutS);
            13:
                Result := SaveReport.SaveAs('', ReportFormat::Xml, OutS);
            14:
                Report.Run(Report::"RX Lower X");
            15:
                Report.Run(Report::"RX RX");
            16:
                Report.Run(Report::"RX R");
            17:
                Report.SaveAs(Report::"RX Bare X", '', ReportFormat::Xml, OutS);
            18:
                Result := BareReport.SaveAs('', ReportFormat::Xml, OutS);
            19:
                Result := Report.SaveAs(Report::"RX Bare X", '', ReportFormat::Html, OutS);
            20:
                Result := Report.SaveAs(Report::"RX Bare X", '', ReportFormat::Xml, OutS);
            21:
                Report.Run(Report::"RX Empty X");
            22:
                Report.Run(Report::"RX Ext Base X");
        end;
        if Result then;
    end;
}

codeunit 51630 "RX T01" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X() begin Cell.Lowered('RX A', '', 1); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); end; }
codeunit 51631 "RX T02" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure RunModal_X() begin Cell.Lowered('RX A', '', 2); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); end; }
codeunit 51632 "RX T03" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure SaveAs_X() begin Cell.Lowered('RX A', '', 3); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); if not Cell.Saved() then Error('SaveAs answered false'); end; }
codeunit 51633 "RX T04" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_Plain_Denied() begin asserterror Cell.Lowered('RX A', '', 4); Error(GetLastErrorText() + '|' + GetLastErrorCode()); end; }
codeunit 51634 "RX T05" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_Entitlements_Denied() begin asserterror Cell.Lowered('RX A', '', 5); Error(GetLastErrorText() + '|' + GetLastErrorCode()); end; }
codeunit 51635 "RX T06" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_TwoSets() begin Cell.Lowered('RX A', 'RX A2', 1); end; }
codeunit 51636 "RX T07" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_RequestWindow() begin Cell.Lowered('RX A', '', 6); end; }
codeunit 51637 "RX T08" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Execute_X() begin Cell.Lowered('RX A', '', 7); end; }
codeunit 51638 "RX T09" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_Variable() begin Cell.Lowered('RX A', '', 8); end; }
codeunit 51639 "RX T10" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_ProcessingOnly() begin Cell.Lowered('RX A', '', 9); end; }
codeunit 51640 "RX T11" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_RequestPage() begin Cell.Lowered('RX A', '', 10); end; }
codeunit 51641 "RX T12" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure SaveAs_X_ResultDropped() begin Cell.Lowered('RX A', '', 11); end; }
codeunit 51643 "RX T14" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure SaveAs_X_Variable() begin Cell.Lowered('RX A', '', 13); end; }
codeunit 51646 "RX T17" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_LowerCase() begin Cell.Lowered('RX A', '', 14); end; }
codeunit 51647 "RX T18" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_RX() begin Cell.Lowered('RX A', '', 15); end; }
codeunit 51648 "RX T19" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_R() begin Cell.Lowered('RX A', '', 16); end; }
codeunit 51649 "RX T20" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure SaveAs_Bare_ResultDropped() begin Cell.Lowered('RX A', '', 17); end; }
codeunit 51650 "RX T21" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure SaveAs_Bare_Variable() begin Cell.Lowered('RX A', '', 18); end; }
codeunit 51651 "RX T22" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure SaveAs_Bare_Html() begin Cell.Lowered('RX A', '', 19); end; }
codeunit 51653 "RX T24" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_EmptyDataset() begin Cell.Lowered('RX A', '', 21); end; }
codeunit 51654 "RX T25" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_WithReportExtension() begin Cell.Lowered('RX A', '', 22); end; }
codeunit 51645 "RX T16" { Subtype = Test; TestPermissions = Disabled; var Cell: Codeunit "RX Cell"; [Test] procedure Run_X_ExecuteGranted() begin Cell.Lowered('RX C', '', 1); if Cell.Rows() <> 1 then Error('rows %1', Cell.Rows()); end; }
"#;

fn results() -> &'static CorpusRuntime {
    static RT: std::sync::OnceLock<CorpusRuntime> = std::sync::OnceLock::new();
    RT.get_or_init(|| run_main(MAIN, &RunOptions::default()))
}

fn result(test: &str) -> &'static al_testrun::runtime::TestResult {
    results()
        .results()
        .iter()
        .find(|r| r.test == test)
        .unwrap_or_else(|| panic!("{test} did not run"))
}

/// The test ran and passed through the assumption.
fn served(test: &str) {
    let r = result(test);
    assert_eq!(r.outcome, Outcome::Pass, "{test}");
    assert!(
        r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
        "{test}: {:?}",
        r.assumptions
    );
}

/// The test is refused for the report's property.
fn refused(test: &str) {
    match &result(test).outcome {
        Outcome::NotRun(why) => assert!(
            why.contains("declares InherentPermissions, outside the starts served"),
            "{test}: {why}"
        ),
        o => panic!("{test}: {o:?}"),
    }
}

#[test]
fn run_runmodal_and_saveas_of_the_measured_shape_run_under_the_assumption() {
    served("Run_X");
    served("RunModal_X");
    served("SaveAs_X");
}

#[test]
fn a_set_that_grants_execute_needs_no_assumption() {
    let r = result("Run_X_ExecuteGranted");
    assert_eq!(r.outcome, Outcome::Pass);
    assert!(
        !r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
        "{:?}",
        r.assumptions
    );
}

#[test]
fn a_report_without_the_property_or_with_entitlements_alone_raises_the_denial() {
    for (test, report) in [
        ("Run_Plain_Denied", "51610 RX Plain"),
        ("Run_Entitlements_Denied", "51612 RX Entitlements"),
    ] {
        let r = result(test);
        match &r.outcome {
            Outcome::Fail(m) => assert!(
                m.contains(&format!("(Report {report} Execute:")) && m.ends_with("|DB:ExecuteObjDenied"),
                "{test}: {m}"
            ),
            o => panic!("{test}: {o:?}"),
        }
        assert!(
            !r.assumptions.contains(&Assumption::ReportInherentPermissionsExecute),
            "{test}"
        );
    }
}

#[test]
fn every_other_start_of_a_report_with_the_property_is_refused() {
    for test in [
        "Run_X_TwoSets",
        "Run_X_RequestWindow",
        "Execute_X",
        "Run_X_Variable",
        "Run_X_ProcessingOnly",
        "Run_X_RequestPage",
        "SaveAs_X_ResultDropped",
        "SaveAs_X_Variable",
        "Run_X_LowerCase",
        "Run_RX",
        "Run_R",
        "SaveAs_Bare_ResultDropped",
        "SaveAs_Bare_Variable",
        "SaveAs_Bare_Html",
        "Run_X_EmptyDataset",
        "Run_X_WithReportExtension",
    ] {
        refused(test);
    }
}
