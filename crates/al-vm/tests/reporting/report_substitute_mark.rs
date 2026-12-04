//! When an Xml `Report.SaveAs` of a report with no layout marks the assumption `substitute-report-every-layout` (al-runner
//! issue 10221, corpus probe PR 1903): only when a subscriber changes the result, by setting NewReportId to another report
//! in SubstituteReport, or by setting Success in OnDocumentReady. A subscriber that only listens marks nothing.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;

/// Two reports with no layout, a SubstituteReport and an OnDocumentReady subscriber with the bodies given, and calls that
/// save report 69811 as Xml to a stream: `Save` statically, `SaveVar` on a report variable (it raises no SubstituteReport).
fn src(substitute: &str, document_ready: &str) -> String {
    format!(
        r#"
table 69810 "SM Row" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Data; Blob) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
report 69811 "SM A" {{ UsageCategory = None; UseRequestPage = false; dataset {{ dataitem(Row; "SM Row") {{ column(Id; Id) {{ }} }} }} }}
report 69812 "SM B" {{ UsageCategory = None; UseRequestPage = false; dataset {{ dataitem(Row; "SM Row") {{ column(Id; Id) {{ }} }} }} }}
codeunit 69813 "SM Log"
{{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T + ';'; end;
    procedure Get(): Text begin exit(Seen); end;
}}
codeunit 69814 "SM Subscribers"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    var Log: Codeunit "SM Log";
    begin
        Log.Add('Sub(' + Format(ReportId) + ')');
        {substitute}
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    var Log: Codeunit "SM Log";
    begin
        Log.Add('Ready(' + Format(ObjectId) + ')');
        {document_ready}
    end;
}}
codeunit 69815 "SM Tests"
{{
    procedure Save(): Text
    var Tmp: Record "SM Row" temporary; Log: Codeunit "SM Log"; OutS: OutStream; Saved: Boolean;
    begin
        Tmp.Data.CreateOutStream(OutS);
        Saved := Report.SaveAs(Report::"SM A", '', ReportFormat::Xml, OutS);
        exit(Format(Saved) + '|' + Log.Get());
    end;

    procedure SaveVar(): Text
    var Tmp: Record "SM Row" temporary; Log: Codeunit "SM Log"; A: Report "SM A"; OutS: OutStream; Saved: Boolean;
    begin
        Tmp.Data.CreateOutStream(OutS);
        Saved := A.SaveAs('', ReportFormat::Xml, OutS);
        exit(Format(Saved) + '|' + Log.Get());
    end;
}}
"#
    )
}

/// The log of the static save and whether it marked the assumption.
fn run(substitute: &str, document_ready: &str) -> (Result<String, Signal>, bool) {
    run_proc("Save", substitute, document_ready)
}

/// The log of `proc` and whether it marked the assumption.
fn run_proc(proc: &str, substitute: &str, document_ready: &str) -> (Result<String, Signal>, bool) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(&src(substitute, document_ready), "SM Tests", proc).map(|v| al_testkit::text(Ok(v)));
    let marked = assumptions::take_hits().contains(&Assumption::SubstituteReportEveryLayout);
    (out, marked)
}

#[test]
fn subscribers_that_only_log_mark_nothing() {
    let (out, marked) = run("", "");
    assert_eq!(out.expect("runs"), "Yes|Sub(69811);Ready(69811);");
    assert!(!marked, "a subscriber that only listens changes no result");
}

#[test]
fn a_subscriber_that_sets_the_same_report_marks_nothing() {
    let (out, marked) = run("NewReportId := ReportId;", "");
    assert_eq!(out.expect("runs"), "Yes|Sub(69811);Ready(69811);");
    assert!(!marked);
}

#[test]
fn a_subscriber_that_sets_another_report_marks() {
    let (out, marked) = run("NewReportId := 69812;", "");
    assert_eq!(out.expect("runs"), "Yes|Sub(69811);Ready(69812);");
    assert!(marked);
}

#[test]
fn a_document_ready_subscriber_that_sets_success_marks() {
    let (out, marked) = run("", "TargetStream.WriteText('mine'); Success := true;");
    assert_eq!(out.expect("runs"), "Yes|Sub(69811);Ready(69811);");
    assert!(marked);
}

#[test]
fn a_report_variable_save_with_a_listening_subscriber_marks_nothing() {
    let (out, marked) = run_proc("SaveVar", "", "");
    assert_eq!(out.expect("runs"), "Yes|Ready(69811);");
    assert!(!marked);
}

#[test]
fn a_report_variable_save_whose_subscriber_sets_success_marks() {
    let (out, marked) = run_proc("SaveVar", "", "Success := true;");
    assert_eq!(out.expect("runs"), "Yes|Ready(69811);");
    assert!(marked);
}
