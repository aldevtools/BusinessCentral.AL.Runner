//! The calls on the row where a refresh left a List in a view of 40 rows or more (al-runner issue 12135, assumption
//! `list-filter-refresh-long-view-calls`): the row triggers a page declares decide whether they have a rule.

use crate::record_copy_reports::{PASS, check, run};

const PAGE: &str = r#"
page <ID> "<NAME>"
{
    PageType = List;
    SourceTable = "LV Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
            action(OpenCard) { RunObject = page "LV Card"; }
            action(OpenLinked) { RunObject = page "LV Card"; RunPageLink = "No." = field("No."); }
            action(OpenViewed) { RunObject = page "LV Card"; RunPageMode = View; }
            action(RunCode) { RunObject = codeunit "LV Code"; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    <TRIGGERS>

    var
        BatchFilter: Integer;
}
"#;

const TABLE: &str = r#"
table 50110 "LV Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
"#;

/// The objects the RunObject actions start. Each says that it ran, in `LV Ran`.
const TARGETS: &str = r#"
codeunit 50112 "LV Ran"
{
    SingleInstance = true;

    procedure Check(ErrorOnRun: Boolean)
    begin
        if ErrorOnRun then
            Refuse := true
        else
            if Refuse then
                Error('the target ran');
    end;

    var
        Refuse: Boolean;
}
page 50111 "LV Card"
{
    PageType = Card;
    SourceTable = "LV Row";

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { }
        }
    }

    trigger OnOpenPage()
    var
        Ran: Codeunit "LV Ran";
    begin
        Ran.Check(false);
    end;
}
codeunit 50111 "LV Code"
{
    trigger OnRun()
    var
        Ran: Codeunit "LV Ran";
    begin
        Ran.Check(false);
    end;
}
"#;

const NEW: &str = "trigger OnNewRecord(BelowxRec: Boolean) begin Rec.Batch := BatchFilter; end;";
const GET: &str = "trigger OnAfterGetRecord() begin end;";
const CURR: &str = "trigger OnAfterGetCurrRecord() begin end;";

fn source(triggers: &str) -> String {
    let page = PAGE
        .replace("<ID>", "50110")
        .replace("<NAME>", "LV Rows")
        .replace("<TRIGGERS>", triggers);
    format!(
        r#"{TABLE}{page}{TARGETS}
codeunit 50110 "LV Tests"
{{
    Subtype = Test;

    local procedure Open(var P: TestPage "LV Rows")
    var
        Row: Record "LV Row";
        I: Integer;
    begin
        for I := 1 to 40 do begin
            Row."No." := I;
            Row.Batch := 1;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
    end;

    [Test]
    procedure PropertyRead()
    var
        P: TestPage "LV Rows";
    begin
        Open(P);
        if not P.NoCtl.Visible() then
            Error('hidden');
    end;

    [Test]
    procedure Action()
    var
        P: TestPage "LV Rows";
    begin
        Open(P);
        P.Nothing.Invoke();
        if P.NoCtl.Value() <> '1' then
            Error('row %1', P.NoCtl.Value());
    end;

    [PageHandler]
    procedure CardOpens(var Card: TestPage "LV Card")
    begin
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('CardOpens')]
    procedure RunPage_ThenReads()
    var
        P: TestPage "LV Rows";
    begin
        Open(P);
        P.OpenCard.Invoke();
        if P.NoCtl.Value() <> '1' then
            Error('row %1', P.NoCtl.Value());
        if not P.NoCtl.Visible() then
            Error('hidden');
        P.Close();
    end;

    [Test]
    [HandlerFunctions('CardOpens')]
    procedure RunPage_ThenAction()
    var
        P: TestPage "LV Rows";
    begin
        Open(P);
        P.OpenCard.Invoke();
        P.Nothing.Invoke();
    end;

    [Test]
    [HandlerFunctions('CardOpens')]
    procedure RunPage_ThenSetValue()
    var
        P: TestPage "LV Rows";
    begin
        Open(P);
        P.OpenCard.Invoke();
        P.BatchCtl.SetValue(1);
    end;

    [Test]
    procedure RunPageLink()
    var
        P: TestPage "LV Rows";
        Ran: Codeunit "LV Ran";
    begin
        Open(P);
        Ran.Check(true);
        P.OpenLinked.Invoke();
    end;

    [Test]
    procedure RunPageMode()
    var
        P: TestPage "LV Rows";
        Ran: Codeunit "LV Ran";
    begin
        Open(P);
        Ran.Check(true);
        P.OpenViewed.Invoke();
    end;

    [Test]
    procedure RunCodeunit()
    var
        P: TestPage "LV Rows";
        Ran: Codeunit "LV Ran";
    begin
        Open(P);
        Ran.Check(true);
        P.RunCode.Invoke();
    end;
}}
"#
    )
}

const NO_ROW: &str = "CurrPage.Update on a page that shows no row";

#[test]
fn the_measured_row_triggers_have_a_rule_on_the_row_of_a_long_view() {
    for triggers in [format!("{NEW}\n{GET}"), format!("{NEW}\n{GET}\n{CURR}")] {
        check(
            &run(&source(&triggers), "LV Tests"),
            &[("PropertyRead", PASS, true), ("Action", PASS, true)],
        );
    }
}

/// The page reads nothing after a RunObject page and stays on its row. Reads and an action have a rule then
/// (corpus-pr3096:"HDF RunObject Tests"); what a SetValue does has no cell.
#[test]
fn after_a_run_object_page_reads_and_actions_have_a_rule() {
    check(
        &run(&source(&format!("{NEW}\n{GET}")), "LV Tests"),
        &[
            ("RunPage_ThenReads", PASS, true),
            ("RunPage_ThenAction", PASS, true),
            ("RunPage_ThenSetValue", NO_ROW, true),
        ],
    );
}

/// A target without a cell refuses before any of its code runs: the target would fail the test with `the target ran`.
#[test]
fn an_unmeasured_run_object_refuses_before_its_target_runs() {
    check(
        &run(&source(&format!("{NEW}\n{GET}")), "LV Tests"),
        &[
            ("RunPageLink", NO_ROW, true),
            ("RunPageMode", NO_ROW, true),
            ("RunCodeunit", NO_ROW, true),
        ],
    );
}

#[test]
fn other_row_triggers_have_none() {
    for triggers in [
        String::new(),
        NEW.to_string(),
        GET.to_string(),
        format!("{GET}\n{CURR}"),
        format!("{NEW}\n{CURR}"),
    ] {
        check(
            &run(&source(&triggers), "LV Tests"),
            &[("PropertyRead", NO_ROW, true), ("Action", NO_ROW, true)],
        );
    }
}
