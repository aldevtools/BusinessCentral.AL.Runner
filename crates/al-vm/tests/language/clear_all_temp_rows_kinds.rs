//! `ClearAll()` over a store that nothing else holds and whose temporary table holds rows, by the kind of its other globals: the
//! rows stay, an array of report or page variables gets new instances, a report's data item is reset, a Dialog with a field is
//! closed, a List or Dictionary of Boolean is empty (open corpus pull request 2845, ClearAllVariableKindTests.al; assumption
//! clear-all-keeps-temp-rows).

use crate::clear_shared_codeunit::run_cell;

const SOURCE: &str = "
table 51980 TkRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
report 51981 TkReport { ProcessingOnly = true; UseRequestPage = false; dataset { dataitem(Line; TkRow) { } }
    procedure Mark() begin N += 1; Line.No := 10 + N; Line.SetRange(No, 1, 3); end;
    procedure State(): Text begin exit(Format(N) + '/' + Format(Line.No) + '/' + Line.GetFilters()); end;
    var N: Integer; }
page 51982 TkPage { SourceTable = TkRow; layout { area(Content) { } } procedure Mark() begin N += 1; end;
    procedure State(): Text begin exit(Format(N)); end; var N: Integer; }
codeunit 51983 TkReports { var TempRow: Record TkRow temporary; Rps: array[2] of Report TkReport;
    procedure Use(What: Integer) begin TempRow.No := 1; TempRow.Insert(); if What > 0 then Rps[1].Mark(); if What > 1 then Rps[2].Mark(); end;
    procedure Again() begin Rps[1].Mark(); end;
    procedure State(): Text begin exit(Format(TempRow.Count()) + ' ' + Rps[1].State() + ' ' + Rps[2].State()); end; }
codeunit 51984 TkPages { var TempRow: Record TkRow temporary; Pgs: array[2] of Page TkPage;
    procedure Use(What: Integer) begin TempRow.No := 1; TempRow.Insert(); if What > 0 then Pgs[1].Mark(); if What > 1 then Pgs[2].Mark(); end;
    procedure Again() begin Pgs[1].Mark(); end;
    procedure State(): Text begin exit(Format(TempRow.Count()) + ' ' + Pgs[1].State() + ' ' + Pgs[2].State()); end; }
codeunit 51985 TkFlags { var TempRow: Record TkRow temporary; L: List of [Boolean]; I: Dictionary of [Integer, Boolean];
        T: Dictionary of [Text, Boolean]; C: Dictionary of [Code[20], Boolean]; Dlg: Dialog; N: Integer;
    procedure Use() begin TempRow.No := 1; TempRow.Insert(); N := 7; L.Add(true); I.Add(1, true); T.Add('a', true); C.Add('A', true);
        Dlg.Open('Row #1###', N); end;
    [TryFunction] procedure Update() begin Dlg.Update(1, 5); end;
    procedure State(): Text begin exit(Format(TempRow.Count()) + ' ' + Format(L.Count()) + Format(I.Count()) + Format(T.Count()) + Format(C.Count()) + Format(N)); end; }
codeunit 51986 TkReportsOwner { var S: Codeunit TkReports; procedure Run(What: Integer): Text var R: Text; begin S.Use(What); ClearAll(); R := S.State(); S.Again(); exit(R + ', ' + S.State()); end; }
codeunit 51987 TkPagesOwner { var S: Codeunit TkPages; procedure Run(What: Integer): Text var R: Text; begin S.Use(What); ClearAll(); R := S.State(); S.Again(); exit(R + ', ' + S.State()); end; }
codeunit 51988 TkFlagsOwner { var S: Codeunit TkFlags; procedure Run(): Text begin S.Use(); ClearAll(); if S.Update() then exit('open'); exit(S.State() + ' ' + GetLastErrorText()); end; }
codeunit 51989 T {
    procedure ReportsUnused(): Text var O: Codeunit TkReportsOwner; begin exit(O.Run(0)); end;
    procedure ReportsFirstUsed(): Text var O: Codeunit TkReportsOwner; begin exit(O.Run(1)); end;
    procedure ReportsBothUsed(): Text var O: Codeunit TkReportsOwner; begin exit(O.Run(2)); end;
    procedure PagesUnused(): Text var O: Codeunit TkPagesOwner; begin exit(O.Run(0)); end;
    procedure PagesFirstUsed(): Text var O: Codeunit TkPagesOwner; begin exit(O.Run(1)); end;
    procedure PagesBothUsed(): Text var O: Codeunit TkPagesOwner; begin exit(O.Run(2)); end;
    procedure Flags(): Text var O: Codeunit TkFlagsOwner; begin exit(O.Run()); end; }
";

fn got(cell: &str) -> String {
    run_cell(SOURCE, cell, vec![]).0
}

// Each element is a new instance afterwards, on its own: a call on the first one leaves the second one alone (ReportsUnused,
// ReportsFirstUsed, ReportsBothUsed; the data item: LineReportUsed).
#[test]
fn an_array_of_report_variables_gets_new_instances() {
    for cell in ["ReportsUnused", "ReportsFirstUsed", "ReportsBothUsed"] {
        assert_eq!(got(cell), "1 0/0/ 0/0/, 1 1/11/No: 1..3 0/0/", "{cell}");
    }
}

// The same for page variables (PagesUnused, PagesFirstUsed, PagesBothUsed).
#[test]
fn an_array_of_page_variables_gets_new_instances() {
    for cell in ["PagesUnused", "PagesFirstUsed", "PagesBothUsed"] {
        assert_eq!(got(cell), "1 0 0, 1 1 0", "{cell}");
    }
}

// BooleansUsed and DialogField.
#[test]
fn a_list_and_a_dictionary_of_boolean_are_empty_and_a_dialog_with_a_field_is_closed() {
    assert_eq!(
        got("Flags"),
        "1 00000 The operation failed because the dialog box is not open."
    );
}
