//! Shapes next to the read rule of a header filter (`read_rule.rs`) that have no case in corpus PR 3115. Each expected value
//! is a standalone BC 28 run of these pages (2026-12-31). The pages are those of `modal_sheet_header_filter_reads`.

use crate::modal_sheet_header_filter_reads::{SOURCE, reads_only};
use crate::record_copy_reports::{PASS, check, run};

/// `text` with the one `from` replaced.
fn with(text: &str, from: &str, to: &str) -> String {
    assert_eq!(text.matches(from).count(), 1, "{from}");
    text.replace(from, to)
}

/// `source` with one test: `rows` rows, a GoToKey to each row of `go`, the filter `filter`, then the action.
fn one_test(source: &str, rows: u32, go: &[u32], filter: &str, reads: &str) -> String {
    let (head, _) = source
        .split_once("    [Test]\n")
        .expect("the tests come last in the source");
    let go: String = go.iter().map(|row| format!("        Go.Add({row});\n")).collect();
    format!(
        "{head}    [Test]\n    [HandlerFunctions('Sheet')]\n    procedure Shape()\n    begin\n{go}        Reads({rows}, 1, '{filter}', '{reads}');\n    end;\n}}\n"
    )
}

/// The sheet of `source` as a page of the type `page_type` over the database table, not modal and opened with the filter `open`.
fn not_modal(source: &str, page_type: &str, open: &str) -> String {
    let (head, rest) = source.split_once("    trigger OnOpenPage()\n").expect("OnOpenPage");
    let (_, rest) = rest
        .split_once("    trigger OnAfterGetRecord()\n")
        .expect("OnAfterGetRecord");
    let filter = match open {
        "" => String::new(),
        open => format!("    trigger OnOpenPage()\n    begin\n        Rec.SetFilter(Batch, '{open}');\n    end;\n\n"),
    };
    let source = format!("{head}{filter}    trigger OnAfterGetRecord()\n{rest}");
    let source = with(
        &source,
        "    PageType = Worksheet;\n",
        &format!("    PageType = {page_type};\n"),
    );
    let source = with(&source, "    SourceTableTemporary = true;\n", "");
    let source = with(&source, "    [HandlerFunctions('Sheet')]\n", "");
    let source = with(&source, "Page.RunModal(Page::\"MSR Sheet\");", "Show();");
    let source = with(
        &source,
        "    [ModalPageHandler]\n    procedure Sheet(var P: TestPage \"MSR Sheet\")\n    var\n",
        "    local procedure Show()\n    var\n        P: TestPage \"MSR Sheet\";\n",
    );
    let source = with(
        &source,
        "        foreach No in Go do\n",
        "        P.OpenEdit();\n        foreach No in Go do\n",
    );
    // The test closes the page: BC closes it when the variable goes out of scope, the runner does not.
    with(
        &source,
        "        P.Look.Invoke();\n",
        "        P.Look.Invoke();\n        P.Close();\n",
    )
}

/// The List with OnAfterGetRecord alone, opened with the filter `open`.
fn list(open: &str, rows: u32, go: u32, filter: &str, reads: &str) -> String {
    let source = with(&reads_only(""), "    InsertAllowed = false;\n", "");
    not_modal(&one_test(&source, rows, &[go], filter, reads), "List", open)
}

fn expect(source: &str, outcome: &str, flagged: bool) {
    check(&run(source, "MSR Tests"), &[("Shape", outcome, flagged)]);
}

/// 15 rows after the row and 44 above: two runs of reads at the filter and at the action.
#[test]
fn a_modal_sheet_with_rows_after_its_row() {
    let reads = "|F;R45;V45;v45;R45-60;R45-25;|A;R45;R45;A45;R45;R45-60;R45-25;R45;";
    expect(&one_test(&reads_only(""), 60, &[45], "<>7", reads), PASS, true);
}

/// Back on the first row after a GoToKey to a later one, and the new view has two loads of rows or more from the row on.
/// The page was shown the end of its view when that GoToKey reached the last row (60 of 60, 45 of 45): one load goes down.
/// A GoToKey whose last load was a full one (row 40 of 60, row 60 of 100) did not show it: no load down.
#[test]
fn a_modal_sheet_held_to_the_end_with_two_loads_below() {
    let down = "|F;V1;v1;R1-6;R8-21;R1;R21-41;R1;R1;C1;|A;R1;A1;R1;R1-6;R8-21;R1;R21-41;R1;R1;C1;";
    let none = "|F;V1;v1;R1-6;R8-21;R1;R1;C1;|A;R1;A1;R1;R1-6;R8-21;R1;R1;C1;";
    for (rows, go, reads) in [(60, 60, down), (45, 45, down), (60, 40, none), (100, 60, none)] {
        expect(&one_test(SOURCE, rows, &[go, 1], "<>7", reads), PASS, true);
    }
}

/// The close reads the row once more, also on views of 8 and 14 rows.
#[test]
fn a_close_after_an_action_on_a_short_view_reads_the_row() {
    let eight = "|F;R5;V5;v5;R5-6;R8;R5-1;|A;R5;R5;A5;R5;R5-6;R8;R5-1;R5;";
    expect(&one_test(&reads_only(""), 8, &[5], "<>7", eight), PASS, true);
    let thirteen = "|F;R5;V5;v5;R5-6;R8-14;R5-1;|A;R5;R5;A5;R5;R5-6;R8-14;R5-1;R5;";
    expect(&one_test(&reads_only(""), 14, &[5], "<>7", thirteen), PASS, true);
}

/// The row stays with 10 rows after it.
#[test]
fn a_list_with_rows_after_the_kept_row() {
    let reads = "|F;R45;V45;v45;R45-55;R45-25;|A;R45;R45;A45;R45;R45-55;R45-25;R45;R25-1;R45;";
    expect(&list("", 80, 45, "..55", reads), PASS, true);
}

/// The row stays as the last one, with a full load behind it before the filter, or as the first row of the old view.
#[test]
fn a_list_whose_kept_row_becomes_the_last() {
    let reads = "|F;R26;V26;v26;R26-6;|A;R26;R26;A26;R26;R26-6;R26;R6-1;R26;";
    expect(&list("", 60, 26, "..26", reads), PASS, true);
    let reads = "|F;V30;v30;R30-10;|A;R30;R30;A30;R30;R30-10;R30;R10-1;R30;";
    expect(&list("30..", 60, 30, "..30", reads), PASS, true);
}

/// The row leaves the view, after a GoToKey whose last load was a full one that ended with the last row of the view: that
/// does not show the end, so the filter reads one load above. The filter's own fill shows it, so the action reads on.
#[test]
fn a_list_whose_row_leaves_the_view() {
    let reads = "|F;R45;V45;v45;R46-60;R46;R44-25;|A;R46;R46;A46;R46;R46-60;R46;R44-25;R46;R25-1;R46;";
    expect(&list("", 60, 45, "<>45", reads), PASS, true);
    let reads = "|F;R35;V35;v35;R34-14;|A;R34;R34;A34;R34;R34-14;R34;R14-1;R34;";
    expect(&list("..40", 60, 35, "..34", reads), PASS, true);
}

/// Opened with a filter and a full load of rows after the row, without and with OnNewRecord.
#[test]
fn a_list_opened_filtered_with_a_full_load_after_the_row() {
    let reads = "|F;R30;V30;v30;R29-9;|A;R29;R29;A29;R29;R29-9;R29;R9-1;R29;";
    expect(&list("..60", 80, 30, "..29", reads), PASS, true);
    let new = "    trigger OnNewRecord(BelowxRec: Boolean)\n    begin\n        Log.Trg('N', Rec.\"No.\");\n    end;\n";
    let source = with(&reads_only(new), "    InsertAllowed = false;\n", "");
    let source = one_test(&source, 80, &[30], "..29", reads);
    expect(&not_modal(&source, "List", "..60"), PASS, true);
}

/// A Worksheet that does not run modal, from row 30, the first of its view, to row 29, the last of the rows with the other
/// value: one load above. The measured page has `InsertAllowed = false`.
#[test]
fn a_worksheet_that_is_not_modal_reads_one_load() {
    let source = with(&reads_only(""), "Row.Batch := I;", "Row.Batch := I div 30;");
    let reads = "|F;V30;v30;R29-9;|A;R29;R29;A29;R29;R29-9;R29;";
    let source = one_test(&source, 59, &[], "0", reads);
    expect(&not_modal(&source, "Worksheet", "1"), PASS, true);
}
