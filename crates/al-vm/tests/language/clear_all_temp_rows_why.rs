//! The text `ClearAll()` refuses with when a global codeunit instance holds temporary rows in a shape the corpus does not
//! pin (`Session::temp_rows_refusal`, al-runner issue 9901): after the common text it names the owner and its kind, the
//! global, the store it holds, each temporary table with rows (by name) and its row count, and why the cell is not
//! measured. The bound store goes through the same text (`clear_all_bound_globals`). A diagnostic only (ADR-009): which
//! shapes refuse does not change.

use crate::clear_shared_codeunit::run_cell;

const SOURCE: &str = "
table 51960 TwRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
table 51961 TwAux { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 51962 TwPub { [IntegrationEvent(false, false)] procedure OnPing() begin end; }
codeunit 51963 TwOnly { EventSubscriberInstance = Manual; var TempRow: Record TwRow temporary;
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::TwPub, 'OnPing', '', false, false)]
    local procedure OnPing() begin end; }
codeunit 51964 TwTwo { var TempRow: Record TwRow temporary; TempAux: Record TwAux temporary;
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); TempRow.No := 2; TempRow.Insert();
        TempAux.No := 1; TempAux.Insert(); end; }
codeunit 51965 TwTableNoOwner { TableNo = TwRow; var Log: Codeunit TwOnly;
    trigger OnRun() begin end;
    procedure Unbound() begin Log.Fill(); ClearAll(); end;
    procedure Bound() begin Log.Fill(); BindSubscription(Log); ClearAll(); end; }
codeunit 51966 TwPlainOwner { var Store: Codeunit TwTwo;
    procedure Run() begin Store.Fill(); ClearAll(); end; }
codeunit 51967 TwArrayOwner { var Stores: array[3] of Codeunit TwOnly;
    procedure Run() begin Stores[1].Fill(); Stores[3].Fill(); ClearAll(); end; }
page 51969 TwPage { SourceTable = TwRow; layout { area(Content) { } } procedure Mark() begin N := 1; end; procedure Get(): Integer begin exit(N); end;
    procedure Give(var T: Record TwRow temporary) begin T.Copy(TempRow, true); end; procedure Bind() begin BindSubscription(Bnd); end;
    var N: Integer; TempRow: Record TwRow temporary; Bnd: Codeunit TwOnly; }
report 51970 TwReport { ProcessingOnly = true; UseRequestPage = false; dataset { dataitem(Line; TwRow) { } }
    procedure Mark() begin N := 1; end; procedure Get(): Integer begin exit(N); end;
    procedure Give(var T: Record TwRow temporary) begin T.Copy(TempRow, true); end; procedure Bind() begin BindSubscription(Bnd); end;
    var N: Integer; TempRow: Record TwRow temporary; Bnd: Codeunit TwOnly; }
codeunit 51971 TwShown { var TempRow: Record TwRow temporary; Dlg: Dialog; Pg: Page TwPage; Rp: Report TwReport;
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); end;
    procedure OpenDialog() begin Dlg.Open('x'); end;
    procedure CloseDialog() begin Dlg.Close(); end;
    procedure MarkPage() begin Pg.Mark(); end;
    procedure MarkReport() begin Rp.Mark(); end;
    procedure PageRecord() begin Pg.SetRecord(TempRow); end;
    procedure ReportRequestPage() begin Rp.UseRequestPage(false); end;
    procedure PageView() begin Pg.SetTableView(TempRow); end;
    procedure ReportView() begin Rp.SetTableView(TempRow); end;
    procedure PageGive(var T: Record TwRow temporary) begin Pg.Give(T); end;
    procedure ReportGive(var T: Record TwRow temporary) begin Rp.Give(T); end;
    procedure PageBind() begin Pg.Bind(); end;
    procedure ReportBind() begin Rp.Bind(); end;
    procedure ReportRan() begin Rp.Run(); end;
    procedure State(): Text begin exit(' page=' + Format(Pg.Get()) + ' report=' + Format(Rp.Get())); end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51972 TwShownOwner { var S: Codeunit TwShown; Outside: Record TwRow temporary;
    procedure Run(What: Integer): Text begin S.Fill(); if What in [1, 2] then S.OpenDialog(); if What = 1 then S.CloseDialog();
        if What = 3 then S.MarkPage(); if What = 4 then S.MarkReport();
        if What = 5 then S.PageRecord(); if What = 6 then S.ReportRequestPage(); if What = 7 then S.ReportRan();
        if What = 8 then S.PageView(); if What = 9 then S.ReportView();
        if What = 10 then S.PageGive(Outside); if What = 11 then S.ReportGive(Outside);
        if What = 12 then S.PageBind(); if What = 13 then S.ReportBind();
        ClearAll(); exit('rows=' + Format(S.Rows()) + S.State()); end; }
codeunit 51968 T {
    procedure ShownUnused(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(0)); end;
    procedure DialogClosed(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(1)); end;
    procedure DialogOpen(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(2)); end;
    procedure PageUsed(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(3)); end;
    procedure ReportUsed(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(4)); end;
    procedure PageRecord(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(5)); end;
    procedure ReportRequestPage(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(6)); end;
    procedure PageView(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(8)); end;
    procedure ReportView(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(9)); end;
    procedure PageShared(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(10)); end;
    procedure ReportShared(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(11)); end;
    procedure PageBound(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(12)); end;
    procedure ReportBound(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(13)); end;
    procedure ReportRan(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(7)); end;
    procedure TableNoUnbound(): Text var O: Codeunit TwTableNoOwner; begin O.Unbound(); exit('ran'); end;
    procedure TableNoBound(): Text var O: Codeunit TwTableNoOwner; begin O.Bound(); exit('ran'); end;
    procedure PlainTwoTables(): Text var O: Codeunit TwPlainOwner; begin O.Run(); exit('ran'); end;
    procedure ArrayElements(): Text var O: Codeunit TwArrayOwner; begin O.Run(); exit('ran'); end; }
";

const COMMON: &str = "refused: ClearAll of a global codeunit variable whose instance holds temporary rows, in a shape the \
                      corpus does not pin: ";

/// The refusal of `cell` when each store also holds a `Byte`, a kind no cell measures.
fn refusal(cell: &str) -> String {
    let unmeasured = SOURCE.replace(
        "var TempRow: Record TwRow temporary;",
        "var B: Byte; TempRow: Record TwRow temporary;",
    );
    run_cell(&unmeasured, cell, vec![]).0
}

// Without the Byte, assumption clear-all-shared-instance resets each unshared store in place and keeps its rows. Cells of
// issue 12493: two tables and array elements, third set A07/A08 (chain with rows) and A06 (array); the owner with a TableNo
// is the chain of A07 with open corpus PR 1800 ClearAllTempRowsRun.al RunUnbound_ClearAllInOnRun :354.
#[test]
fn a_measured_store_with_rows_is_reset_in_place() {
    for cell in ["TableNoUnbound", "PlainTwoTables", "ArrayElements"] {
        assert_eq!(run_cell(SOURCE, cell, vec![]).0, "ran", "{cell}");
    }
}

// A store with a global of a kind no cell measures under the owner with a TableNo, not bound and bound by
// BindSubscription (the example of issue 9901): one text, from one owner.
#[test]
fn the_refusal_names_the_tableno_owner_its_global_store_table_and_why() {
    let named = "owner \"TwTableNoOwner\" (a TableNo codeunit), global \"Log\" holds \"TwOnly\", temporary table \"TwRow\" \
                 holds 1 row; global \"B\" of \"TwOnly\" is a Byte, a kind the corpus does not pin (depth 0)";
    assert_eq!(refusal("TableNoUnbound"), format!("{COMMON}{named}"));
    assert_eq!(refusal("TableNoBound"), format!("{COMMON}{named}"));
}

// Two tables with rows are named in the order of their names, each with its row count.
#[test]
fn the_refusal_names_each_table_by_name_with_its_rows() {
    let got = refusal("PlainTwoTables");
    let named = "owner \"TwPlainOwner\" (a plain codeunit), global \"Store\" holds \"TwTwo\", temporary table \"TwAux\" \
                 holds 1 row, temporary table \"TwRow\" holds 2 rows; ";
    assert!(got.starts_with(&format!("{COMMON}{named}")), "{got}");
}

// A global array names the store of each element whose table holds rows, with its tables.
#[test]
fn the_refusal_of_an_array_names_the_store_of_each_element_with_rows() {
    let got = refusal("ArrayElements");
    let named = "owner \"TwArrayOwner\" (a plain codeunit), global \"Stores\" holds \"TwOnly\" in element 1, temporary \
                 table \"TwRow\" holds 1 row, \"TwOnly\" in element 3, temporary table \"TwRow\" holds 1 row; ";
    assert!(got.starts_with(&format!("{COMMON}{named}")), "{got}");
}

// A store that declares a Dialog, a page and a report variable keeps its rows whether or not a call used them; the page and the report
// get a new instance and an open Dialog is closed (open corpus pull request 2845, ClearAllVariableTests.al :26 to :116; assumption
// clear-all-keeps-temp-rows). A page or a report variable that ran or got a record or a view keeps the refusal: no cell measures it.
#[test]
fn a_store_with_a_dialog_a_page_and_a_report_variable_refuses_only_a_run_or_a_view_of_them() {
    for cell in ["ShownUnused", "DialogClosed", "DialogOpen", "PageUsed", "ReportUsed"] {
        assert_eq!(run_cell(SOURCE, cell, vec![]).0, "rows=1 page=0 report=0", "{cell}");
    }
    for (cell, why) in [
        (
            "PageRecord",
            "global \"Pg\" of \"TwShown\" is a page variable that ran, that a page method used or that another variable \
             shares (depth 0)",
        ),
        (
            "PageView",
            "global \"Pg\" of \"TwShown\" is a page variable that ran, that a page method used or that another variable \
             shares (depth 0)",
        ),
        (
            "ReportRequestPage",
            "global \"Rp\" of \"TwShown\" is a report variable a report method used (depth 0)",
        ),
        (
            "ReportView",
            "global \"Rp\" of \"TwShown\" is a report variable a report method used (depth 0)",
        ),
        (
            "ReportRan",
            "global \"Rp\" of \"TwShown\" is a report variable a report method used (depth 0)",
        ),
    ] {
        let got = run_cell(SOURCE, cell, vec![]).0;
        assert!(got.starts_with(COMMON) && got.ends_with(why), "{cell}: {got}");
    }
}

// A page or a report variable gets a new instance, but not when a record outside the store shares a temporary table it
// holds: no cell measures what that record reads after the reset.
#[test]
fn a_page_or_report_variable_whose_temporary_table_a_record_shares_is_refused() {
    for (cell, global) in [("PageShared", "Pg"), ("ReportShared", "Rp")] {
        let got = run_cell(SOURCE, cell, vec![]).0;
        let why =
            format!("another variable shares a temporary table global \"{global}\" of \"TwShown\" holds (depth 0)");
        assert!(got.starts_with(COMMON) && got.ends_with(&why), "{cell}: {got}");
    }
}

// Nor when it holds a codeunit that BindSubscription binds: no cell measures the binding after the new instance.
#[test]
fn a_page_or_report_variable_that_holds_a_bound_codeunit_is_refused() {
    for cell in ["PageBound", "ReportBound"] {
        let got = run_cell(SOURCE, cell, vec![]).0;
        assert!(
            got.starts_with(COMMON) && got.ends_with("the store holds a codeunit bound by BindSubscription"),
            "{cell}: {got}"
        );
    }
}
