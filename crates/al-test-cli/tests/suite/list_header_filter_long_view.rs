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

const NEW: &str = "trigger OnNewRecord(BelowxRec: Boolean) begin Rec.Batch := BatchFilter; end;";
const GET: &str = "trigger OnAfterGetRecord() begin end;";
const CURR: &str = "trigger OnAfterGetCurrRecord() begin end;";

fn source(triggers: &str) -> String {
    let page = PAGE
        .replace("<ID>", "50110")
        .replace("<NAME>", "LV Rows")
        .replace("<TRIGGERS>", triggers);
    format!(
        r#"{TABLE}{page}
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
