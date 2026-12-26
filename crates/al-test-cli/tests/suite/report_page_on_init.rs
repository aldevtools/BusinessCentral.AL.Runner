//! Which tests take assumption `report-page-on-init-place` (al-vm `reports/page_on_init_gate.rs`): one test per line of the gate.
//! The place itself is measured by corpus pull request 2707 and by corpus:"LT Y2 RP OnInit First Use".

use al_builtins::assumptions::Assumption;
use al_builtins::dotnet_sigs::{PASSWORD_GENERATOR, TENANT_SETTINGS_HELPER};
use al_test_cli::report::Outcome;

/// A report whose request page's OnInit is `on_init`, and the test body `test`, which passes. Whether it took the assumption.
fn rests_with(on_init_report: &str, on_init: &str, test: &str) -> bool {
    let source = format!(
        r#"
table 61700 "PO Row" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
table 61705 "PO Blob" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Data; Blob) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 61701 "PO Single" {{ SingleInstance = true; var Kept: Integer; procedure Count() begin Kept += 1; end; }}
codeunit 61702 "PO Event"
{{
    [IntegrationEvent(false, false)] procedure OnAsk() begin end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PO Event", 'OnAsk', '', false, false)] local procedure Answers() begin end;
}}
enum 61706 "PO Kind" {{ value(0; First) {{ }} value(4; Second) {{ }} }}
dotnet
{{
    assembly("Microsoft.Dynamics.Nav.Ncl") {{ type("{TENANT_SETTINGS_HELPER}"; "PO Settings") {{ }} }}
    assembly("Microsoft.Dynamics.Nav.Types") {{ type("{PASSWORD_GENERATOR}"; "PO Password") {{ }} }}
}}
report 61703 "PO Rep"
{{
    ProcessingOnly = true;
    dataset {{ dataitem(Item; "PO Row") {{ }} }}
    requestpage {{ trigger OnInit() var Row: Record "PO Row"; Single: Codeunit "PO Single"; Ask: Codeunit "PO Event";
        Settings: DotNet "PO Settings"; Password: DotNet "PO Password"; begin {on_init} end; }}
    trigger OnInitReport() begin {on_init_report} end;
    var N: Integer; Other: Integer;
    procedure SetN() begin N := 7; end;
    procedure SetOther() begin Other := 7; end;
}}
codeunit 61704 T
{{
    Subtype = Test;
    [MessageHandler] procedure Shown(Text: Text) begin end;
    [Test] {handler} procedure Case() var R: Report "PO Rep"; Row: Record "PO Row"; Single: Codeunit "PO Single"; begin {test} end;
}}"#,
        handler = if on_init.starts_with("Message") {
            "[HandlerFunctions('Shown')]"
        } else {
            ""
        },
    );
    let got = al_testkit::outcomes_and_marks_in(&source, "T");
    let [(_, Outcome::Pass, marks)] = got.as_slice() else {
        panic!("{on_init}: {got:?}");
    };
    marks.contains(&Assumption::ReportPageOnInitPlace)
}

/// The first use is a method, then the report runs.
const METHOD: &str = "R.UseRequestPage(false); R.Run();";
/// The first use is the run.
const RUN: &str = "Report.Run(Report::\"PO Rep\", false);";

fn rests(on_init: &str, test: &str) -> bool {
    rests_with("", on_init, test)
}

#[test]
fn an_on_init_that_sets_the_reports_own_variables_is_clean() {
    assert!(!rests("N := 1;", METHOD));
    assert!(!rests("N := 1;", RUN));
}

#[test]
fn what_the_code_names_but_does_not_run_is_clean() {
    for what in [
        "Error('raised')",
        "Message('shown')",
        "Row.Insert()",
        "Commit()",
        "Ask.OnAsk()",
    ] {
        assert!(!rests(&format!("if N = 5 then {what};"), METHOD), "{what}");
    }
}

#[test]
fn a_write_at_a_method_rests_and_at_a_procedure_or_a_run_does_not() {
    let write = "Row.Id := 9; Row.Insert();";
    assert!(rests(write, METHOD));
    assert!(!rests(write, RUN));
    assert!(!rests(write, "R.SetOther(); R.UseRequestPage(false); R.Run();"));
}

#[test]
fn a_commit_a_message_and_a_subscriber_at_a_method_rest() {
    assert!(rests("Commit();", METHOD));
    assert!(rests("Message('shown');", METHOD));
    assert!(rests("Ask.OnAsk();", METHOD));
}

/// The OnInit of Microsoft's Copy Company asks Environment Information, which asks .NET (codeunit 80290 `CopyCompany_ThroughCompaniesPageAction`).
#[test]
fn a_call_that_only_answers_is_clean() {
    for answers in [
        "if Settings.IsSandbox() then N := 1;",
        "if Database.UserId() <> '' then N := 1;",
        "if CurrentClientType() <> ClientType::Web then N := 1;",
        "N := Date2DMY(WorkDate(), 3);",
        "N := Enum::\"PO Kind\"::Second.AsInteger();",
    ] {
        assert!(!rests(answers, METHOD), "{answers}");
    }
}

#[test]
fn a_call_that_lasts_without_a_trace_rests_at_a_method() {
    for lasts in [
        "Randomize(7);",
        "WorkDate(20300101D);",
        "GlobalLanguage(1030);",
        "if Password.GeneratePassword(10, 1) = '' then N := 1;",
    ] {
        assert!(rests(lasts, METHOD), "{lasts}");
        assert!(!rests(lasts, RUN), "{lasts}");
    }
    assert!(!rests(
        "if N = 5 then if Password.GeneratePassword(10, 1) = '' then N := 1;",
        METHOD
    ));
}

#[test]
fn a_work_date_or_a_language_set_before_the_run_rests() {
    for sets in ["WorkDate(20300101D);", "GlobalLanguage(1030);"] {
        assert!(
            rests("N := 1;", &format!("R.UseRequestPage(false); {sets} R.Run();")),
            "{sets}"
        );
        assert!(
            !rests("N := 1;", &format!("{sets} R.UseRequestPage(false); R.Run();")),
            "{sets}"
        );
    }
}

#[test]
fn an_error_at_a_method_rests() {
    assert!(rests("Error('raised');", "asserterror R.UseRequestPage(false);"));
}

#[test]
fn an_on_init_that_names_the_report_or_a_data_item_rests_at_a_method_and_at_a_run() {
    for names in [
        "if CurrReport.UseRequestPage() then;",
        "if Item.GetFilters() <> '' then;",
    ] {
        assert!(rests(names, METHOD), "{names}");
        assert!(rests(names, RUN), "{names}");
    }
}

#[test]
fn a_single_instance_variable_rests_where_code_of_its_codeunit_runs_before_the_report() {
    assert!(rests(
        "Single.Count();",
        "R.UseRequestPage(false); Single.Count(); R.Run();"
    ));
    assert!(!rests(
        "Single.Count();",
        "Single.Count(); R.UseRequestPage(false); R.Run(); Single.Count();"
    ));
    assert!(!rests("N := 1;", "R.UseRequestPage(false); Single.Count(); R.Run();"));
}

#[test]
fn a_read_rests_only_when_something_wrote_before_the_run() {
    let read = "if Row.FindFirst() then N := Row.Id;";
    let writes_between = "R.UseRequestPage(false); Row.Id := 3; Row.Insert(); R.Run();";
    assert!(rests(read, writes_between));
    assert!(!rests(read, METHOD));
    assert!(!rests("N := 1;", writes_between));
}

#[test]
fn a_procedure_before_the_run_rests_where_it_names_a_variable_of_the_on_init() {
    assert!(rests("N := 1;", "R.UseRequestPage(false); R.SetN(); R.Run();"));
    assert!(!rests("N := 1;", "R.UseRequestPage(false); R.SetOther(); R.Run();"));
}

#[test]
fn an_on_init_after_a_quit_rests() {
    assert!(rests_with("CurrReport.Quit();", "N := 1;", RUN));
}

/// BC 28.5: the variable has a new instance after the error, and both triggers run again (`InitRaises_V_SetN_SetN`).
#[test]
fn the_first_use_after_an_error_in_on_init_report_runs_both_triggers_again_and_rests() {
    let test = "Row.Id := 1; Row.Insert(); Commit(); asserterror R.SetOther(); Row.Get(1); Row.Delete(); R.SetOther();
        if Row.Count() <> 1 then Error('rows %1', Row.Count()); Row.FindFirst(); if Row.Id <> 9 then Error('id %1', Row.Id);";
    assert!(rests_with(
        "if Item.Get(1) then Error('raised');",
        "Row.Id := 9; Row.Insert();",
        test
    ));
}

/// BC 28.5: `InitGetFails_SaveAs_Used`, `PageGetFails_SaveAs_Used` and the two `_Rec` ones.
#[test]
fn a_static_save_as_whose_answer_is_used_answers_false_after_an_error_in_one_of_the_triggers() {
    let save = |record: &str| {
        format!(
            "SaveIt({record}); end;
            local procedure SaveIt(Ref: Variant) var B: Record \"PO Blob\" temporary; O: OutStream; View: RecordRef; Saved: Boolean;
            begin B.Data.CreateOutStream(O);
                if Ref.IsRecord() then begin View.GetTable(Ref); Saved := Report.SaveAs(Report::\"PO Rep\", '', ReportFormat::Xml, O, View); end
                else Saved := Report.SaveAs(Report::\"PO Rep\", '', ReportFormat::Xml, O);
                if Saved then Error('saved'); if StrPos(GetLastErrorText(), 'does not exist') = 0 then Error('text <%1>', GetLastErrorText());"
        )
    };
    for record in ["1", "Row"] {
        let test = save(record);
        assert!(rests_with("", "Row.Get(-1);", &test), "page {record}");
        assert!(rests_with("Item.Get(-1);", "", &test), "report {record}");
    }
}
