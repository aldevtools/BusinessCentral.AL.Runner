//! A report's own members called without a receiver inside the report (`UseRequestPage(false); RunModal();` in a
//! procedure of the report). The receiver form `Rep.UseRequestPage(false)` is pinned by
//! corpus:"Test Write Tx Test Boundary"/WriteTxBoundary_Test11_AReportMayWriteUnderNone; AL resolves a bare member name inside an object to the object itself, so
//! the call without the receiver is the same call. BC compiles it (never reject code BC accepts, ADR-009).

use al_testkit::{boolean, error_message, run_in};

const SRC: &str = r#"
table 50960 "RSM Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

report 50961 "RSM Seek"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset
    {
        dataitem(Row; "RSM Row")
        {
        }
    }
    requestpage
    {
        layout { area(Content) { field(FoundField; Found) { ApplicationArea = All; } } }
    }
    trigger OnPreReport()
    begin
        Found := true;
    end;

    var
        Found: Boolean;

    local procedure GetResult(): Boolean
    begin
        UseRequestPage(false);
        RunModal();
        exit(Found);
    end;

    procedure Seek(): Boolean
    begin
        exit(GetResult());
    end;
}

codeunit 50962 "RSM Caller"
{
    procedure Go(): Boolean
    var
        Rep: Report "RSM Seek";
    begin
        exit(Rep.Seek());
    end;
}
"#;

#[test]
fn use_request_page_without_a_receiver_inside_the_report_runs() {
    assert!(boolean(run_in(SRC, "RSM Caller", "Go")));
}

/// Without `UseRequestPage(false)` the request page would open, and with no handler the call fails: the bare call set
/// the flag on the instance that runs.
#[test]
fn without_the_bare_use_request_page_the_request_page_opens() {
    let src = SRC.replace("        UseRequestPage(false);\n", "");
    let e = error_message(run_in(&src, "RSM Caller", "Go"));
    assert!(e.contains("Unhandled UI: RequestPage 50961"), "{e}");
}

const IN_TRIGGER: &str = r#"
table 50963 "RSM Row2"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

report 50964 "RSM Self Trigger"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "RSM Row2") { } }
    trigger OnPreReport()
    begin
        RunModal();
    end;
}

codeunit 50965 "RSM Caller2"
{
    procedure Go()
    var
        Rep: Report "RSM Self Trigger";
    begin
        Rep.UseRequestPage(false);
        Rep.RunModal();
    end;
}
"#;

/// The bare `RunModal()` in a trigger would run the report inside its own run: not pinned, refused.
#[test]
fn a_bare_run_modal_in_a_trigger_of_the_report_is_refused() {
    match run_in(IN_TRIGGER, "RSM Caller2", "Go") {
        Err(al_builtins::native::Signal::Unsupported(why)) => assert!(why.contains("not pinned"), "{why}"),
        other => panic!("{other:?}"),
    }
}

/// The bare report methods are the `CurrReport.` form, also on a report variable never run and from a report extension
/// (corpus:"LT Y36 BRM Tests"/Y36_BareGetter_OnUnrunVariable, corpus:"LT Y36 BRM Tests"/Y36_BareGetter_InsideRun_NoRequestWindow, corpus:"LT Y36 BRM Tests"/Y36_BareGetter_InsideRun_RequestWindow, corpus:"LT Y36 BRM Tests"/WithoutRows, corpus:"LT Y36 BRM Tests"/Y36_BareSetter_ThenRun, corpus:"LT Y36 BRM Tests"/Y36_ExtBareSetter_ThenRun, corpus:"LT Y36 BRM Tests"/Y36_BareGetter_AfterVariableSetter, corpus:"LT Y36 BRM Tests"/Y36_BareSetTableView_ThenRun): UseRequestPage is No for `UseRequestPage = false`,
/// a variable setter is seen by the bare getter, the bare setter in an extension is seen by the variable, ObjectId names
/// the report, and a bare SetTableView filters the next run.
const BARE: &str = r#"
table 50966 "RSM Row3"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

report 50967 "RSM Bare"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "RSM Row3")
        {
            trigger OnAfterGetRecord()
            begin
                Log.Add(Format(Row.Id) + ';');
            end;
        }
    }
    var
        Log: Codeunit "RSM Log";

    procedure GetUseRp(): Boolean
    begin
        exit(UseRequestPage());
    end;

    procedure Id(): Text
    begin
        exit(ObjectId(false) + ' ' + Format(IsReadOnly()) + ' ' + Format(PrintOnlyIfDetail()));
    end;

    procedure SetView(var R: Record "RSM Row3")
    begin
        SetTableView(R);
    end;
}

codeunit 50970 "RSM Log"
{
    SingleInstance = true;
    var
        Seen: Text;

    procedure Add(Entry: Text)
    begin
        Seen += Entry;
    end;

    procedure Take(): Text
    begin
        exit(Seen);
    end;
}

reportextension 50968 "RSM Bare Ext" extends "RSM Bare"
{
    procedure ExtSetUseRp(Value: Boolean)
    begin
        UseRequestPage(Value);
    end;
}

codeunit 50969 "RSM Caller3"
{
    procedure Go(): Text
    var
        Rep: Report "RSM Bare";
        Log: Codeunit "RSM Log";
        R: Record "RSM Row3";
        Result: Text;
        I: Integer;
    begin
        for I := 1 to 3 do begin
            R.Id := I;
            R.Insert();
        end;
        Result := Format(Rep.GetUseRp());
        Rep.UseRequestPage(true);
        Result += ' ' + Format(Rep.GetUseRp());
        Rep.ExtSetUseRp(false);
        Result += ' ' + Format(Rep.UseRequestPage()) + ' ' + Rep.Id();
        R.SetRange(Id, 2);
        Rep.SetView(R);
        Rep.Run();
        exit(Result + ' ' + Log.Take());
    end;
}
"#;

#[test]
fn bare_report_methods_are_the_currreport_form() {
    assert_eq!(
        al_testkit::text(run_in(BARE, "RSM Caller3", "Go")),
        "No Yes No Report 50967 No No 2;"
    );
}

/// The bare `UseRequestPage()` read in the OnPreReport trigger itself (al-runner issue 7413): the setting of the instance, as
/// the bare form in a procedure OnPreReport calls (corpus:"LT Y36 BRM Tests"/Y36_BareGetter_InsideRun_NoRequestWindow, corpus:"LT Y36 BRM Tests"/Y36_BareGetter_InsideRun_RequestWindow, corpus:"LT Y36 BRM Tests"/WithoutRows, corpus:"LT Y36 BRM Tests"/Y36_BareSetter_ThenRun) and the
/// `CurrReport.` form in the trigger (corpus:"LT P147 Urp PreGet Test"/P147_Urp_PreGet_RunWithoutRequestPage, corpus:"LT P147 Urp PreGet Test"/PwTryRunModalId, corpus:"LT P147 Urp PreGet Test"/PwTryRunVarNoRp, corpus:"LT P147 Urp PreGet Test"/PW_Urp_PreGet_RunModalWithoutRequestPage, also for the static
/// `RunModal(id, false)`). The corpus has no bare read in the trigger body itself.
const PRE_READ: &str = r#"
table 50970 "RSM Row4" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50971 "RSM Log" { SingleInstance = true; var T: Text; procedure Add(S: Text) begin T += S + ';'; end; procedure Take() R: Text begin R := T; T := ''; end; }
report 50972 "RSM Pre Read"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "RSM Row4") { __ITEM__ } }
    requestpage { layout { area(Content) { field(D; Dummy) { } } } }
    trigger OnPreReport()
    begin
        __PRE__
    end;
    var L: Codeunit "RSM Log"; Dummy: Text[10];
}
codeunit 50973 "RSM Caller4"
{
    procedure Go(): Text
    var Rep: Report "RSM Pre Read"; L: Codeunit "RSM Log";
    begin
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Report.RunModal(Report::"RSM Pre Read", false);
        Report.Run(Report::"RSM Pre Read", false);
        exit(L.Take());
    end;
}
"#;

fn pre_read(pre: &str, item: &str) -> String {
    PRE_READ.replace("__PRE__", pre).replace("__ITEM__", item)
}

#[test]
fn a_bare_use_request_page_read_in_on_pre_report_reads_the_instance_setting() {
    let src = pre_read(
        "L.Add('bare=' + Format(UseRequestPage()) + ' curr=' + Format(CurrReport.UseRequestPage()));",
        "",
    );
    assert_eq!(
        al_testkit::text(run_in(&src, "RSM Caller4", "Go")),
        "bare=No curr=No;bare=No curr=No;bare=No curr=No;"
    );
}

/// The bare read in a data item trigger of a run without its request page answers false (reports/bare-report-member/
/// corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_Run, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_RunModal, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunModalFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_Run_RequestPageOk, `predataitem cond=first`).
#[test]
fn a_bare_use_request_page_read_in_a_data_item_trigger_answers_the_run() {
    let item = "trigger OnPreDataItem() begin if not UseRequestPage() then L.Add('x'); end;";
    assert_eq!(
        al_testkit::text(run_in(&pre_read("", item), "RSM Caller4", "Go")),
        "x;x;x;"
    );
}

/// The bare setter in OnPreReport is not pinned: refused.
#[test]
fn a_bare_use_request_page_elsewhere_in_a_trigger_is_still_refused() {
    match run_in(&pre_read("UseRequestPage(false);", ""), "RSM Caller4", "Go") {
        Err(al_builtins::native::Signal::Unsupported(why)) => {
            assert!(why.contains("a bare `UseRequestPage`"), "{why}")
        }
        other => panic!("{other:?}"),
    }
}
