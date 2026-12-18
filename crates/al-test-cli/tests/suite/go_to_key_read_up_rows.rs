//! GoToKey in a ModalPageHandler on a list that opened on the last row of its descending view in a secondary key (al-runner issue
//! 8172; corpus:"LT WD Modal GoToKey Desc"). The corpus measures four cells of rows held and rows above them: 21 held
//! with 9 above (30 rows, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_Last, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_First) and 5 held with none above (5 rows, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_FiveRows). 45 rows hold 21 with 24 above and 60 rows with 39 above (WdModalGoToKeyDescSecondary.al). Every other count follows the same steps under the assumption `go-to-key-read-up-rule`.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const OBJECTS: &str = r#"
table 62790 "GKU Doc"
{
    fields { field(1; "No."; Code[20]) { } field(2; "Posting Date"; Date) { } }
    keys { key(PK; "No.") { Clustered = true; } key(ByDate; "Posting Date") { } }
}
codeunit 62791 "GKU Log"
{
    SingleInstance = true;
    var Lines: Text;
    procedure Add(Line: Text) begin if Lines <> '' then Lines += ','; Lines += Line; end;
    procedure Take(): Text var R: Text; begin R := Lines; Lines := ''; exit(R); end;
}
page 62792 "GKU Docs"
{
    PageType = List; SourceTable = "GKU Doc"; SourceTableView = sorting("Posting Date") order(descending);
    Editable = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(No; Rec."No.") { } field(PostingDate; Rec."Posting Date") { } } } }
    trigger OnAfterGetRecord() var Log: Codeunit "GKU Log"; begin Log.Add('R:' + Rec."No."); end;
    trigger OnAfterGetCurrRecord() var Log: Codeunit "GKU Log"; begin Log.Add('C:' + Rec."No."); end;
}
"#;

/// The corpus test's shape (corpus:"LT WD Modal GoToKey Desc"/Seed, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_Last, corpus:"LT WD Modal GoToKey Desc"/PickDescHandler: a blank record handed to RunModal) for `rows` rows and the wanted key `want`.
fn outcome(rows: u32, want: &str) -> (Outcome, Vec<Assumption>) {
    outcome_from(rows, want, "Clear(Doc);")
}

/// The same with `before` in place of the Clear before RunModal.
fn outcome_from(rows: u32, want: &str, before: &str) -> (Outcome, Vec<Assumption>) {
    let src = format!(
        "{OBJECTS}
codeunit 62793 T
{{
    Subtype = Test;
    var WantedNo: Code[20]; GoLog: Text;
    [Test] [HandlerFunctions('PickHandler')] procedure Go() var Doc: Record \"GKU Doc\"; i: Integer; begin
        Doc.DeleteAll();
        for i := 1 to {rows} do begin
            Doc.\"No.\" := 'D' + Format(i, 2, '<Integer,2><Filler Character,0>');
            Doc.\"Posting Date\" := 20260101D + i;
            Doc.Insert();
        end;
        {before}
        WantedNo := '{want}';
        if Page.RunModal(Page::\"GKU Docs\", Doc) <> Action::LookupOK then Error('answer');
        if Doc.\"No.\" <> '{want}' then Error('picked %1', Doc.\"No.\");
    end;
    [ModalPageHandler] procedure PickHandler(var Docs: TestPage \"GKU Docs\") var Log: Codeunit \"GKU Log\"; begin
        Log.Take();
        if not Docs.GoToKey(WantedNo) then Error('GoToKey');
        GoLog := Log.Take();
        Docs.OK().Invoke();
    end;
}}"
    );
    let (_, outcome, marks) = al_testkit::outcomes_and_marks_in(&src, "T").remove(0);
    (outcome, marks)
}

fn assert_clean(rows: u32, want: &str) {
    assert_eq!(outcome(rows, want), (Outcome::Pass, vec![]), "{rows} rows, {want}");
}

fn assert_flagged(rows: u32, want: &str) {
    let expected = (Outcome::Pass, vec![Assumption::GoToKeyReadUpRule]);
    assert_eq!(outcome(rows, want), expected, "{rows} rows, {want}");
}

// The measured cells run: 30 rows (:146 D01, :165 D30), 5 rows (:184 D02), 45 rows (D45, D30, D03) and 60 rows (D60) in
// WdModalGoToKeyDescSecondary.al (BC 28.4).
#[test]
fn the_pinned_counts_run_clean() {
    for (rows, want) in [
        (30, "D01"),
        (30, "D30"),
        (5, "D02"),
        (45, "D45"),
        (45, "D30"),
        (45, "D03"),
        (60, "D60"),
    ] {
        assert_clean(rows, want);
    }
}

// Rows above the 21 held that no pinned case has, fewer and more than the largest pinned count (39 above, at 60 rows).
#[test]
fn other_counts_of_rows_above_run_under_the_assumption() {
    for rows in [31, 35, 41, 70] {
        assert_flagged(rows, "D01");
    }
}

// No row above, and a number of rows held that no pinned case has: 6 (fewer than a window) and 21 (the open read filled it).
#[test]
fn other_counts_of_rows_held_run_under_the_assumption() {
    for rows in [6, 21] {
        assert_flagged(rows, "D02");
    }
}

// A list that opens on the first row of its view (RunModal gets the last row inserted) reads no rows up and keeps main's path: a
// GoToKey with 14 rows below the window runs as before.
#[test]
fn a_list_opened_on_its_first_row_keeps_its_path() {
    assert_eq!(outcome_from(35, "D01", "").0, Outcome::Pass);
}
