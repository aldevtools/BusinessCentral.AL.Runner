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
codeunit 51963 TwOnly { EventSubscriberInstance = Manual; var TempRow: Record TwRow temporary; D: Dictionary of [Text, Integer];
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::TwPub, 'OnPing', '', false, false)]
    local procedure OnPing() begin end; }
codeunit 51964 TwTwo { var TempRow: Record TwRow temporary; TempAux: Record TwAux temporary; D: Dictionary of [Text, Integer];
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
page 51969 TwPage { SourceTable = TwRow; layout { area(Content) { } } procedure Mark() begin N := 1; end; procedure Get(): Integer begin exit(N); end; var N: Integer; }
report 51970 TwReport { ProcessingOnly = true; UseRequestPage = false;
    procedure Mark() begin N := 1; end; procedure Get(): Integer begin exit(N); end; var N: Integer; }
codeunit 51971 TwShown { var TempRow: Record TwRow temporary; Dlg: Dialog; Pg: Page TwPage; Rp: Report TwReport;
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); end;
    procedure OpenDialog() begin Dlg.Open('x'); end;
    procedure CloseDialog() begin Dlg.Close(); end;
    procedure MarkPage() begin Pg.Mark(); end;
    procedure MarkReport() begin Rp.Mark(); end;
    procedure PageRecord() begin Pg.SetRecord(TempRow); end;
    procedure ReportView() begin Rp.UseRequestPage(false); end;
    procedure ReportRan() begin Rp.Run(); end;
    procedure State(): Text begin exit(' page=' + Format(Pg.Get()) + ' report=' + Format(Rp.Get())); end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51972 TwShownOwner { var S: Codeunit TwShown;
    procedure Run(What: Integer): Text begin S.Fill(); if What in [1, 2] then S.OpenDialog(); if What = 1 then S.CloseDialog();
        if What = 3 then S.MarkPage(); if What = 4 then S.MarkReport();
        if What = 5 then S.PageRecord(); if What = 6 then S.ReportView(); if What = 7 then S.ReportRan();
        ClearAll(); exit('rows=' + Format(S.Rows()) + S.State()); end; }
codeunit 51968 T {
    procedure ShownUnused(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(0)); end;
    procedure DialogClosed(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(1)); end;
    procedure DialogOpen(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(2)); end;
    procedure PageUsed(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(3)); end;
    procedure ReportUsed(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(4)); end;
    procedure PageRecord(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(5)); end;
    procedure ReportView(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(6)); end;
    procedure ReportRan(): Text var O: Codeunit TwShownOwner; begin exit(O.Run(7)); end;
    procedure TableNoUnbound(): Text var O: Codeunit TwTableNoOwner; begin O.Unbound(); exit('ran'); end;
    procedure TableNoBound(): Text var O: Codeunit TwTableNoOwner; begin O.Bound(); exit('ran'); end;
    procedure PlainTwoTables(): Text var O: Codeunit TwPlainOwner; begin O.Run(); exit('ran'); end;
    procedure ArrayElements(): Text var O: Codeunit TwArrayOwner; begin O.Run(); exit('ran'); end; }
";

const COMMON: &str = "refused: ClearAll of a global codeunit variable whose instance holds temporary rows, in a shape the \
                      corpus does not pin: ";

fn refusal(cell: &str) -> String {
    run_cell(SOURCE, cell, vec![]).0
}

// A store with a Dictionary of a kind no cell measures under the owner with a TableNo (the buffer alone runs: corpus
// ClearAllTempStoreOwnerTests.al TableNoTemp_Procedure :60 and TableNoTemp_Bound_Procedure :465), not bound and bound by
// BindSubscription (the example of issue 9901): one text, from one owner.
#[test]
fn the_refusal_names_the_tableno_owner_its_global_store_table_and_why() {
    let named = "owner \"TwTableNoOwner\" (a TableNo codeunit), global \"Log\" holds \"TwOnly\", temporary table \"TwRow\" \
                 holds 1 row; global \"D\" of \"TwOnly\" is a Dictionary of [Text, Integer], a kind the corpus does not \
                 pin (depth 0)";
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
        assert_eq!(refusal(cell), "rows=1 page=0 report=0", "{cell}");
    }
    for (cell, why) in [
        (
            "PageRecord",
            "global \"Pg\" of \"TwShown\" is a page variable that ran, that a page method used or that another variable \
             shares (depth 0)",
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
        let got = refusal(cell);
        assert!(got.starts_with(COMMON) && got.ends_with(why), "{cell}: {got}");
    }
}
