//! modify() and columns on data items a dependency's report extension adds beside a data item of the report (ADR-075, assumption
//! `report-dependency-sibling-items`). The fixtures copy the shape of corpus pull request 2717 on reports 302 and 35. One test per
//! cell with the name of the cell, then the starts `al-vm reports/dependency_items.rs` serves and refuses.

use super::reportext_xapp_order::run_marked;
use super::user_reports::{all_pass, run_with_deps};
use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SOL: &str = "lo.sol.BeforePre|hi.sol.BeforePre|lo.sol.AfterPre|hi.sol.AfterPre|lo.sol.BeforeAGR|hi.sol.BeforeAGR|lo.sol.AfterAGR|hi.sol.AfterAGR|lo.sol.BeforePost|hi.sol.BeforePost|lo.sol.AfterPost|hi.sol.AfterPost";
const SV: &str = "lo.sv.BeforePre|lo.sv.AfterPre|lo.sv.BeforeAGR|lo.sv.AfterAGR|lo.sv.BeforePost|lo.sv.AfterPost";
const ASM: &str = "lo.asm.BeforePre|hi.asm.BeforePre|lo.asm.AfterPre|hi.asm.AfterPre|lo.asm.BeforeAGR|hi.asm.BeforeAGR|lo.asm.AfterAGR|hi.asm.AfterAGR|lo.asm.BeforePost|hi.asm.BeforePost|lo.asm.AfterPost|hi.asm.AfterPost";

/// The log of an item that reads no row.
fn no_row(log: &str) -> String {
    let events: Vec<&str> = log.split('|').filter(|event| !event.ends_with("AGR")).collect();
    events.join("|")
}

fn run(test: &str) -> Vec<(String, Outcome)> {
    run_with_deps(
        &[
            include_str!("../fixtures/dependency-sibling-items-base.al"),
            include_str!("../fixtures/dependency-sibling-items-owner.al"),
            include_str!("../fixtures/dependency-sibling-items-consumer.al"),
        ],
        test,
    )
}

/// A test codeunit whose one test inserts the rows and runs `body`; `Demand` is the variable of the report like 302.
fn codeunit(handler: &str, asm_qty: i32, body: &str) -> String {
    let (attribute, handler) = match handler {
        "" => (String::new(), String::new()),
        code => (
            "[HandlerFunctions('PageHandler')]".to_string(),
            format!(
                "[RequestPageHandler] procedure PageHandler(var Page: TestRequestPage \"Get Demand\") begin {code} end;"
            ),
        ),
    };
    format!(
        "codeunit 50899 T {{ Subtype = Test; TestPermissions = Disabled;
        [Test] {attribute} procedure Cell()
        var Demand: Report \"Get Demand\"; Entries: Report \"Doc Entries\"; Trace: Codeunit \"Demand Trace\";
            Buffer: Record \"Demand Row\" temporary; Output: OutStream; Input: InStream; Line: Text; Xml: Text;
        begin
            Add('ITEM', 1, 0); Add('SOL', 1, 5); Add('SV', 1, 5); Add('ASM', 1, {asm_qty});
            Add('SERVENTRY', 1, 1); Add('SERVENTRY', 2, 1); Add('CAPENTRY', 1, 1); Add('CAPENTRY', 2, 1);
            Commit();
            Buffer.Data.CreateOutStream(Output);
            {body}
        end;
        {handler}
        local procedure Add(NewKind: Code[10]; Number: Integer; NewQty: Decimal) var Row: Record \"Demand Row\"; begin
            Row.Kind := NewKind; Row.\"No.\" := Number; Row.Qty := NewQty; Row.Insert();
        end;
        local procedure Same(What: Text; Actual: Text; Expected: Text) begin
            if Actual <> Expected then Error('%1: %2, expected %3', What, Actual, Expected);
        end; }}"
    )
}

/// A cell on report 302: RunModal of a report variable, OK on its request page.
fn demand_cell(demand: &str, asm_qty: i32, mode: i32, flag: bool, log: &str, sales: &str, assembly: &str) {
    let body = format!(
        "Trace.SetMode({mode}); Demand.SetParameters('{demand}'); Demand.RunModal();
        Same('log', Trace.Read(), '{log}'); Same('sales', Demand.GetSales(), '{sales}'); Same('assembly', Demand.GetAssembly(), '{assembly}');"
    );
    let handler = format!("Page.RmiFlag.SetValue({flag}); Page.OK().Invoke();");
    all_pass(run(&codeunit(&handler, asm_qty, &body)));
}

/// A cell on report 35: the values of `column` in the dataset `save` writes.
fn column_cell(save: &str, column: &str, kind: &str) {
    let has = |n: i32| format!("if not Xml.Contains('<Column name=\"{column}\">{kind}:{n}</Column>') then Error(Xml);");
    let read = "Buffer.Data.CreateInStream(Input, TextEncoding::UTF8); while not Input.EOS() do begin Input.ReadText(Line); Xml += Line; end;";
    all_pass(run(&codeunit("", 5, &format!("{save} {read} {} {}", has(1), has(2)))));
}

fn refused(handler: &str, body: &str, why: &str) {
    let outcomes = run(&codeunit(handler, 5, body));
    assert!(
        matches!(&outcomes[0].1, Outcome::NotRun(text) if text.contains(why)),
        "{body}: {outcomes:?}"
    );
}

/// The log with the request page field of the lower extension set.
fn flagged(log: &str) -> String {
    let mark = |event: &str| format!("{event}{}", if event.starts_with("lo.") { "+flag" } else { "" });
    log.split('|').map(mark).collect::<Vec<_>>().join("|")
}

#[test]
fn modify_added_data_item_demand_all_every_trigger_kind_runs_through_both_extensions_in_object_id_order() {
    let log = format!("{SOL}|{SV}|{ASM}");
    demand_cell("ALL", 5, 0, false, &log, "5;", "5;");
}

#[test]
fn modify_added_data_item_demand_sales_orders_service_and_assembly_items_break_but_their_pre_post_triggers_run() {
    let log = format!("{SOL}|{}|{}", no_row(SV), no_row(ASM));
    demand_cell("SOL", 5, 0, false, &log, "5;", "");
}

#[test]
fn modify_added_data_item_demand_assembly_components_sales_and_service_items_break_but_their_pre_post_triggers_run() {
    let log = format!("{}|{}|{ASM}", no_row(SOL), no_row(SV));
    demand_cell("ASM", 5, 0, false, &log, "", "5;");
}

#[test]
fn modify_added_data_item_zero_remaining_quantity_no_row_trigger_for_the_line_but_pre_and_post_triggers_run() {
    let log = format!("{SOL}|{SV}|{}", no_row(ASM));
    demand_cell("ALL", 0, 0, false, &log, "5;", "");
}

#[test]
fn modify_added_data_item_break_in_on_before_pre_data_item_the_test_line_is_not_read_and_later_triggers_still_run() {
    let log = format!("{SOL}|{SV}|{}", no_row(ASM));
    demand_cell("ALL", 5, 2, false, &log, "5;", "");
}

#[test]
fn modify_added_data_item_break_in_on_after_pre_data_item_the_test_line_is_not_read_and_later_triggers_still_run() {
    let log = format!("{SOL}|{SV}|{}", no_row(ASM));
    demand_cell("ALL", 5, 3, false, &log, "5;", "");
}

#[test]
fn modify_added_data_item_skip_in_on_before_after_get_record_does_not_stop_the_row_or_the_other_triggers() {
    let log = format!(
        "{SOL}|{SV}|{}",
        ASM.replace("lo.asm.BeforeAGR", "lo.asm.BeforeAGR|lo.asm.SkipBefore")
    );
    demand_cell("ALL", 5, 4, false, &log, "5;", "5;");
}

#[test]
fn modify_added_data_item_skip_in_on_after_after_get_record_does_not_stop_the_other_triggers() {
    let log = format!(
        "{SOL}|{SV}|{}",
        ASM.replace("lo.asm.AfterAGR", "lo.asm.AfterAGR|lo.asm.SkipAfter")
    );
    demand_cell("ALL", 5, 5, false, &log, "5;", "5;");
}

#[test]
fn modify_added_data_item_row_written_in_the_triggers_own_trigger_sees_the_on_before_write_not_the_on_after_write() {
    let log = format!("{SOL}|{SV}|{ASM}");
    demand_cell("ALL", 5, 1, false, &log, "14;", "12;");
}

#[test]
fn modify_added_data_item_request_page_field_of_the_extension_triggers_read_the_value_set_in_the_handler() {
    let log = flagged(&format!("{SOL}|{SV}|{ASM}"));
    demand_cell("ALL", 5, 0, true, &log, "5;", "5;");
}

#[test]
fn column_on_added_data_item_service_ledger_entry_dataset_holds_one_value_per_row() {
    column_cell(
        "Entries.SaveAs('', ReportFormat::Xml, Output);",
        "RmiServRow",
        "SERVENTRY",
    );
}

#[test]
fn column_on_added_data_item_capacity_ledger_entry_dataset_holds_one_value_per_row() {
    column_cell(
        "Entries.SaveAs('', ReportFormat::Xml, Output);",
        "RmiCapRow",
        "CAPENTRY",
    );
}

#[test]
fn static_save_as_to_xml_holds_the_added_columns() {
    let save = "Report.SaveAs(Report::\"Doc Entries\", '', ReportFormat::Xml, Output);";
    column_cell(save, "RmiServRow", "SERVENTRY");
}

// corpus:"Rpt Multi-Line DataItem View": Run with a request page the handler cancels.
#[test]
fn run_cancelled_request_page_runs_nothing() {
    let body = "Demand.SetParameters('ALL'); Demand.Run(); Same('log', Trace.Read(), '');";
    all_pass(run(&codeunit("Page.Cancel().Invoke();", 5, body)));
}

// corpus:"Rpt Multi-Line DataItem View": Run with an error of the request page handler.
#[test]
fn run_error_in_the_request_page_handler_reaches_the_test() {
    let body =
        "Demand.SetParameters('ALL'); asserterror Demand.Run(); Same('error', GetLastErrorText(), 'From the handler');";
    all_pass(run(&codeunit("Error('From the handler');", 5, body)));
}

/// Runs `start`, which runs the triggers of demand "All", and compares the log and what the variable holds afterwards.
fn start_cell(handler: &str, start: &str, sales: &str, assembly: &str) {
    let log = format!("{SOL}|{SV}|{ASM}");
    let body = format!(
        "{start} Same('log', Trace.Read(), '{log}');
        Same('sales', Demand.GetSales(), '{sales}'); Same('assembly', Demand.GetAssembly(), '{assembly}');"
    );
    all_pass(run(&codeunit(handler, 5, &body)));
}

// corpus-pr2727:"RMI Run Added DataItems"/Run_Ok_DemandAll: the triggers run as with RunModal, the variable is empty afterwards.
#[test]
fn run_after_ok_runs_the_triggers_and_leaves_the_variable_empty() {
    start_cell(
        "Page.OK().Invoke();",
        "Demand.SetParameters('ALL'); Demand.Run();",
        "",
        "",
    );
}

const START: &str = "a report whose extension uses a data item of another extension starts only with";

#[test]
fn execute_of_a_variable_and_with_a_parameters_text_refuses() {
    refused("", "Demand.Execute('');", START);
    refused(
        "",
        "Report.Execute(Report::\"Get Demand\", '<ReportParameters />');",
        START,
    );
}

// al-runner issue 10582, "RXM Start Tests" S11.
#[test]
fn execute_by_id_with_empty_parameters_runs() {
    all_pass(run(&codeunit("", 5, "Report.Execute(Report::\"Get Demand\", '');")));
}

#[test]
fn print_refuses() {
    refused("", "Demand.Print('');", START);
}

// al-runner issue 10582, "RXM Start Tests" S02 and S03.
#[test]
fn run_and_run_modal_without_a_request_page_run() {
    let start = "Demand.SetParameters('ALL'); Demand.UseRequestPage(false);";
    start_cell("", &format!("{start} Demand.Run();"), "", "");
    start_cell("", &format!("{start} Demand.RunModal();"), "5;", "5;");
}

// al-runner issue 10582, "RXM Start Tests" S08 and S09.
#[test]
fn static_run_and_run_modal_run() {
    for start in ["Run", "RunModal"] {
        let body = format!("Report.{start}(Report::\"Get Demand\");");
        all_pass(run(&codeunit("Page.OK().Invoke();", 5, &body)));
    }
}

#[test]
fn save_as_in_another_format_refuses() {
    refused("", "Entries.SaveAs('', ReportFormat::Pdf, Output);", START);
    refused(
        "",
        "Report.SaveAs(Report::\"Doc Entries\", '', ReportFormat::Excel, Output);",
        START,
    );
}

#[test]
fn save_as_of_a_variable_with_parameters_refuses() {
    refused(
        "",
        "Entries.SaveAs('<ReportParameters />', ReportFormat::Xml, Output);",
        START,
    );
}

#[test]
fn run_request_page_and_word_xml_part_refuse() {
    refused("Page.OK().Invoke();", "Xml := Demand.RunRequestPage();", START);
    refused(
        "Page.OK().Invoke();",
        "Xml := Report.RunRequestPage(Report::\"Get Demand\");",
        START,
    );
    refused("", "Xml := Entries.WordXmlPart();", START);
}

/// A report whose extension in the depended-on app has the higher object id, saved to XML. The consumer modifies the item that
/// extension adds; `owner` and `consumer` are (dataset part, other part) of the two extensions.
fn lower_id_in_the_consumer(owner: (&str, &str), consumer: (&str, &str)) -> (Outcome, Vec<Assumption>) {
    let base = "table 50850 R { fields { field(1; K; Integer) { } field(2; Data; Blob) { } } keys { key(PK; K) { } } }
        report 50850 Rep { dataset { dataitem(Root; R) { column(K; K) { } dataitem(Nested; R) { column(N; K) { } } } }
            requestpage { layout { area(Content) { } } } }";
    let owner = format!(
        "reportextension 50862 Own extends Rep {{ dataset {{ addafter(Nested) {{ dataitem(Added; R) {{ }} }} {} }} {} }}",
        owner.0, owner.1
    );
    let consumer = format!(
        "reportextension 50861 Con extends Rep {{ dataset {{ modify(Added) {{ trigger OnAfterPreDataItem() begin end; }} {} }} {} }}",
        consumer.0, consumer.1
    );
    let test = "codeunit 50899 T { Subtype = Test; TestPermissions = Disabled; [Test] procedure Cell()
        var Buffer: Record R temporary; Output: OutStream; begin
            Buffer.Data.CreateOutStream(Output); Report.SaveAs(Report::Rep, '', ReportFormat::Xml, Output);
        end; }";
    let names: Vec<String> = (0..4).map(|i| format!("app{i}")).collect();
    let apps: [(&str, &[usize]); 4] = [(base, &[]), (&owner, &[0]), (&consumer, &[0, 1]), (test, &[0, 1, 2])];
    let (mut outcomes, mut hits) = run_marked(&apps, &names);
    (outcomes.remove(0).1, hits.pop().map_or_else(Vec::new, |(_, ids)| ids))
}

// The extensions of the depended-on app apply first (corpus pull request 2717: 99000858 and 99000965 of Base Application against
// 68753 to 68755).
#[test]
fn lower_id_in_the_consumer_runs_where_the_order_cannot_be_seen() {
    let marked = (
        Outcome::Pass,
        vec![
            Assumption::ReportDependencySiblingItems,
            Assumption::ReportExtIndependentAppOrder,
        ],
    );
    assert_eq!(lower_id_in_the_consumer(("", ""), ("", "")), marked);
}

// Where the order can be seen it is the same one (assumption `report-ext-independent-app-order`, corpus pull request 2134,
// DependencyPath_A2B2D1_DatasetAndTriggers: ids falling along the path), so the consumer finds the item the owner adds.
#[test]
fn lower_id_in_the_consumer_runs_in_dependency_order_where_the_order_can_be_seen() {
    let modify = "modify(Nested) { trigger OnAfterPreDataItem() begin end; }";
    let report_trigger = "trigger OnPreReport() begin end;";
    let page_trigger = "requestpage { trigger OnOpenPage() begin end; }";
    // RunRequestPage lists the fields of both extensions in an order.
    let page_field = |name: &str| {
        format!(
            "requestpage {{ layout {{ addlast(Content) {{ field({name}; {name}) {{ }} }} }} }} var {name}: Integer;"
        )
    };
    let (field_a, field_b) = (page_field("A"), page_field("B"));
    for (what, owner, consumer) in [
        ("one item", (modify, ""), (modify, "")),
        (
            "one anchor",
            ("", ""),
            ("addafter(Nested) { dataitem(Extra; R) { } }", ""),
        ),
        ("report triggers", ("", report_trigger), ("", report_trigger)),
        ("request page triggers", ("", page_trigger), ("", page_trigger)),
        ("request page fields", ("", &field_a), ("", &field_b)),
    ] {
        // Flagged with the ids of both rules: the modified item of another extension and the order. Where two apps add at one
        // anchor, the insert rule itself is pinned.
        let marked = (
            Outcome::Pass,
            vec![
                Assumption::ReportDependencySiblingItems,
                Assumption::ReportExtIndependentAppOrder,
            ],
        );
        assert_eq!(lower_id_in_the_consumer(owner, consumer), marked, "{what}");
    }
}
