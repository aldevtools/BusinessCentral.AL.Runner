//! `CurrReport.TargetFormat()` as AL formats it, in the triggers of a report and of a reportextension, and its refusal
//! in a trigger nothing measured. Values: corpus:"LT CI Report Run Leads"/PostReport_ReportRun_ReportRunModal_SaveAs
//! (Xml) and corpus PR 2970 (`report-target-format`).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

use super::chain_numbers::manifest;

const APP: &str = r#"
codeunit 50910 "TFM Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take() Taken: Text begin Taken := Entries; Entries := ''; end;
}

report 50911 "TFM Report"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Numbers; "TFM Row")
        {
            DataItemTableView = where(Id = const(1));
            column(Id; Id) { }
            trigger OnAfterGetRecord() begin Log.Add('rec=' + Format(CurrReport.TargetFormat())); end;
        }
    }
    trigger OnPreReport() begin Log.Add('pre=' + Format(CurrReport.TargetFormat())); end;
    trigger OnPostReport() begin Log.Add('post=' + Format(CurrReport.TargetFormat())); end;
    var Log: Codeunit "TFM Log";
}

reportextension 50912 "TFM Ext" extends "TFM Report"
{
    trigger OnPreReport() begin Trace.Add('ext.pre=' + Format(CurrReport.TargetFormat())); end;
    trigger OnPostReport() begin Trace.Add('ext.post=' + Format(CurrReport.TargetFormat())); end;
    var Trace: Codeunit "TFM Log";
}

report 50913 "TFM Other Trigger"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Numbers; "TFM Row")
        {
            DataItemTableView = where(Id = const(1));
            column(Id; Id) { }
            trigger OnPreDataItem() begin Message(Format(CurrReport.TargetFormat())); end;
        }
    }
}

report 50917 "TFM Base Proc"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Numbers; "TFM Row")
        {
            column(Id; Id) { }
        }
    }
    procedure FromBase(): Text begin exit(Format(CurrReport.TargetFormat())); end;
}

reportextension 50918 "TFM Base Proc Ext" extends "TFM Base Proc"
{
    trigger OnPreReport() begin Trace.Add('ext.pre=' + FromBase()); end;
    var Trace: Codeunit "TFM Log";
}

codeunit 50914 "TFM Tests"
{
    Subtype = Test;

    var Log: Codeunit "TFM Log";

    [Test]
    procedure BaseProcedureFromExtensionTrigger()
    var
        TempBlob: Codeunit "TFM Stream";
        OutStr: OutStream;
    begin
        TempBlob.Create(OutStr);
        Report.SaveAs(Report::"TFM Base Proc", '', ReportFormat::Xml, OutStr);
        Expect('ext.pre=Xml;');
    end;

    [Test]
    procedure SaveAsXml()
    var
        TempBlob: Codeunit "TFM Stream";
        OutStr: OutStream;
        Row: Record "TFM Row";
    begin
        Row.Id := 1;
        Row.Insert();
        TempBlob.Create(OutStr);
        Report.SaveAs(Report::"TFM Report", '', ReportFormat::Xml, OutStr);
        Expect('pre=Xml;ext.pre=Xml;rec=Xml;post=Xml;ext.post=Xml;');
    end;

    [Test]
    procedure PreDataItemIsRefused()
    var
        TempBlob: Codeunit "TFM Stream";
        OutStr: OutStream;
    begin
        TempBlob.Create(OutStr);
        Report.SaveAs(Report::"TFM Other Trigger", '', ReportFormat::Xml, OutStr);
    end;

    local procedure Expect(Wanted: Text)
    var Got: Text;
    begin
        Got := Log.Take();
        if Got <> Wanted then
            Error('got %1', Got);
    end;
}

codeunit 50915 "TFM Stream"
{
    var Row: Record "TFM Row" temporary;
    procedure Create(var OutStr: OutStream) begin Row.Data.CreateOutStream(OutStr); end;
}

table 50916 "TFM Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }
"#;

fn run() -> CorpusRuntime {
    let app = AppSource {
        id: "main".into(),
        name: "Main".into(),
        dependencies: Vec::new(),
        files: vec![("Main.al".into(), APP.into())],
    };
    CorpusRuntime::try_run_suites_with(
        vec![app],
        vec![al_sema::AppKind::Workspace],
        &[manifest("Me")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("the run starts")
}

#[test]
fn the_format_is_written_as_business_central_writes_it_and_an_unmeasured_trigger_is_refused() {
    let rt = run();
    let outcome = |test: &str| rt.results().iter().find(|r| r.test == test).map(|r| r.outcome.clone());
    assert_eq!(outcome("SaveAsXml"), Some(Outcome::Pass), "{:?}", rt.results());
    match outcome("PreDataItemIsRefused") {
        Some(Outcome::NotRun(why)) => assert!(why.contains("CurrReport.TargetFormat() here"), "{why}"),
        other => panic!("{other:?}"),
    }
}

/// The procedure is the report's, the trigger is the extension's: not the clean pinned case, which is the report's own.
#[test]
fn a_report_procedure_called_from_an_extension_trigger_runs_under_the_assumption() {
    let rt = run();
    let result = rt
        .results()
        .iter()
        .find(|r| r.test == "BaseProcedureFromExtensionTrigger")
        .expect("the test runs");
    assert_eq!(result.outcome, Outcome::Pass, "{:?}", rt.results());
    let ids: Vec<_> = result.assumptions.iter().map(|a| a.info().id).collect();
    assert_eq!(ids, ["report-target-format"]);
}
