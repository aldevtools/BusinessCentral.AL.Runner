//! `TestPage.Filter.GetFilter` of a Boolean or Option field: the record handed to Page.Run reads `1` or `0` where its own
//! GetFilter reads `Yes`, whatever the page declares; a single value the TestPage set on a field without a filter reads `Yes`
//! (an OptionCaption's caption) until a SetFilter replaces a filter; after an action that follows a TestPage SetFilter, after
//! Close, and on a temporary page handed a database record whose view has stored rows, the page reads as main reads
//! (`pages/filter_reading.rs`, assumptions testfilter-view-filter-number and testfilter-test-set-filter-reread). A Card whose
//! action filtered its row away lands on the next row that passes, or closes; opened with OpenEdit it lands only when the
//! action left Rec's row as it was (`pages/card_action_landing.rs`, assumption card-action-filtered-row-lands).

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50140 "Bool Rec Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { } field(2; Open; Boolean) { } field(3; Positive; Boolean) { }
        field(4; Size; Option) { OptionMembers = First,Second; OptionCaption = 'Alpha,Beta'; }
    }
    keys { key(PK; "Entry No.") { } }
}
page 50141 "Bool Rec List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
}
page 50143 "Bool Rec Editable List"
{
    PageType = List; SourceTable = "Bool Rec Entry";
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
}
page 50144 "Bool Rec Card"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } } }
    actions
    {
        area(Processing)
        {
            action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; }
            action(SetNone) { trigger OnAction() begin Rec.SetRange("Entry No.", 9); end; }
            action(SetPositive) { trigger OnAction() begin Rec.SetRange(Positive, true); end; }
            action(SetOpenGetOne) { trigger OnAction() begin Rec.SetRange(Open, true); Rec.Get(1); end; }
        }
    }
}
page 50146 "Bool Rec Events Card"
{
    PageType = Card; SourceTable = "Bool Rec Entry";
    layout { area(Content) { group(G) { field("Entry No."; Rec."Entry No.") { } } } }
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
    var L: Codeunit "Bool Rec Log";
    trigger OnAfterGetRecord() begin L.Add('R' + Format(Rec."Entry No.")); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Format(Rec."Entry No.")); end;
}
codeunit 50147 "Bool Rec Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(E: Text) begin Entries += E + ' '; end;
    procedure Take(): Text var R: Text; begin R := Entries; Clear(Entries); exit(R); end;
}
page 50145 "Bool Rec Temp List"
{
    PageType = List; SourceTable = "Bool Rec Entry"; SourceTableTemporary = true; Editable = false;
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
}
codeunit 50142 T
{
    procedure CardActionFiltersRowAway(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenView();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionAfterAFilter(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Positive := true; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Positive := true; E.Insert();
        P.OpenView();
        P.SetPositive.Invoke();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionOpenEdit(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenEdit();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionGetOne(Edit: Boolean): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        E."Entry No." := 3; E.Open := false; E.Insert();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.GoToKey(3);
        P.SetOpenGetOne.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure CardActionGetOneOpenView(): Text
    begin
        exit(CardActionGetOne(false));
    end;

    procedure CardActionGetOneOpenEdit(): Text
    begin
        exit(CardActionGetOne(true));
    end;

    procedure CardActionRowTriggers(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Events Card"; L: Codeunit "Bool Rec Log";
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E."Entry No." := 2; E.Open := true; E.Insert();
        P.OpenView();
        L.Take();
        P.SetOpen.Invoke();
        exit(P."Entry No.".Value() + ': ' + L.Take());
    end;

    procedure CardActionLeavesNoRow(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Card";
    begin
        E."Entry No." := 1; E.Insert();
        P.OpenView();
        P.SetNone.Invoke();
        exit(P."Entry No.".Value());
    end;

    procedure TempListHandedDatabaseRecord(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List"; Got: Text;
    begin
        E."Entry No." := 1; E.Open := true; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure TempListHandedNoStoredRow(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List"; Got: Text;
    begin
        E."Entry No." := 1; E.Open := false; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure TempListHandedDatabaseRecordWalk(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List";
    begin
        E."Entry No." := 1; E.Open := true; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        exit(Format(P.First()));
    end;

    procedure TempListHandedDatabaseRecordGoToKey(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Temp List";
    begin
        E."Entry No." := 1; E.Open := true; E.Insert();
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Temp List", E);
        exit(Format(P.GoToKey(1)));
    end;

    procedure TwoSetTableViewsThenRun(): Text
    var E: Record "Bool Rec Entry"; L: Page "Bool Rec List"; P: TestPage "Bool Rec List";
    begin
        E.SetRange(Positive, true);
        L.SetTableView(E);
        E.Reset();
        E.SetRange(Open, true);
        L.SetTableView(E);
        P.Trap();
        L.Run();
        exit(P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive));
    end;

    procedure OptionCaptionSteps(): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Size, 'Second');
        Got := P.Filter.GetFilter(Size);
        P.Filter.SetFilter(Size, 'Beta');
        Got += '|' + P.Filter.GetFilter(Size);
        P.Filter.SetFilter(Size, 'Beta');
        Got += '|' + P.Filter.GetFilter(Size);
        P.Close();
        exit(Got);
    end;

    procedure Typed(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetRange(Open, true);
        E.SetRange(Positive, false);
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive) + '|' + E.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure AsText(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetFilter(Open, '%1', true);
        E.SetFilter(Positive, 'Yes');
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive);
        P.Close();
        exit(Got);
    end;

    procedure TestPageSteps(): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Open, 'Yes');
        Got := P.Filter.GetFilter(Open);
        P.Filter.SetFilter(Positive, 'yes');
        Got += '|' + P.Filter.GetFilter(Positive);
        P.Filter.SetFilter(Open, 'Yes');
        Got += '|' + P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure ActionAfterTestPageSetFilter(): Text
    var P: TestPage "Bool Rec List"; Got: Text;
    begin
        P.OpenView();
        P.Filter.SetFilter(Positive, 'Yes');
        P.SetOpen.Invoke();
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive);
        P.Close();
        exit(Got);
    end;

    procedure RunCloseOpenView(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        P.OpenView();
        P.SetOpen.Invoke();
        Got += '|' + P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure EditableList(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec Editable List"; Got: Text;
    begin
        E.SetRange(Open, true);
        P.Trap();
        Page.Run(Page::"Bool Rec Editable List", E);
        Got := P.Filter.GetFilter(Open);
        P.Close();
        exit(Got);
    end;
}
"#;

#[test]
fn a_boolean_the_handed_record_filters_reads_as_a_number() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "Typed")), "1|0|Yes");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
    assert_eq!(text(run_in(SRC, "T", "AsText")), "1|1");
}

#[test]
fn a_value_the_test_page_set_reads_yes_until_a_filter_is_replaced() {
    take_hits();
    // `yes` on a field without a filter applies nothing; the replaced Open reads its number.
    assert_eq!(text(run_in(SRC, "T", "TestPageSteps")), "Yes||1");
    assert!(take_hits().contains(&Assumption::TestFilterTestSetFilterReread));
}

#[test]
fn an_action_after_a_test_page_set_filter_keeps_mains_text() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "ActionAfterTestPageSetFilter")), "Yes|Yes");
    assert!(take_hits().is_empty());
}

#[test]
fn a_closed_page_reopened_reads_only_its_own_filters() {
    assert_eq!(text(run_in(SRC, "T", "RunCloseOpenView")), "1|1");
}

#[test]
fn an_editable_list_reads_the_number_as_every_page_does() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "EditableList")), "1");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn a_temporary_page_handed_a_database_record_whose_view_has_stored_rows_keeps_mains_answer() {
    // BC shows the stored rows of the view (HandedFilterPageFacts.al:2377 PT_Reads); the runner shows the page's own empty
    // table (al-runner issue 10166), so the page reads as main reads it.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "TempListHandedDatabaseRecord")), "Yes");
    assert!(!take_hits().contains(&Assumption::TestFilterViewFilterNumber));
    assert_eq!(text(run_in(SRC, "T", "TempListHandedDatabaseRecordWalk")), "No");
    assert_eq!(text(run_in(SRC, "T", "TempListHandedDatabaseRecordGoToKey")), "No");
}

#[test]
fn a_temporary_page_handed_a_database_record_whose_view_has_no_stored_row_reads_the_number() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "TempListHandedNoStoredRow")), "1");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn an_option_caption_the_test_page_set_reads_as_the_caption_and_a_member_name_applies_nothing() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "OptionCaptionSteps")), "|Beta|1");
    assert!(take_hits().contains(&Assumption::TestFilterTestSetFilterReread));
}

#[test]
fn a_card_action_that_filters_away_its_row_lands_on_the_next_row_that_passes() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionFiltersRowAway")), "2");
    assert!(take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_action_on_a_view_that_already_had_a_filter_keeps_mains_row() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionAfterAFilter")), "1");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_page_variable_whose_view_was_set_twice_reads_the_last_view_as_numbers() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "TwoSetTableViewsThenRun")), "1|");
    assert!(take_hits().contains(&Assumption::TestFilterViewFilterNumber));
}

#[test]
fn a_plain_card_lands_after_an_action_that_moved_rec_to_a_failing_row() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionGetOneOpenView")), "2");
    assert!(take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_opened_with_open_edit_keeps_mains_row_after_an_action_that_moved_rec() {
    // HandedFilterCardLanding.al:956 measures OpenEdit with the SetRange body only.
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionGetOneOpenEdit")), "1");
    assert!(!take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_opened_with_open_edit_lands_the_same() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionOpenEdit")), "2");
    assert!(take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_with_row_triggers_lands_and_reads_the_end_row_once_then_the_landed_row() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "CardActionRowTriggers")), "2: R1 R2 R2 C2 ");
    assert!(take_hits().contains(&Assumption::CardActionFilteredRowLands));
}

#[test]
fn a_card_action_that_leaves_no_row_closes_the_card() {
    let r = run_in(SRC, "T", "CardActionLeavesNoRow");
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Error(e)) if e.message == "The TestPage is not open."),
        "{r:?}"
    );
}
