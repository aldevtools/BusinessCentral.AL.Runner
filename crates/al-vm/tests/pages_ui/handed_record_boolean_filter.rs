//! `TestPage.Filter.GetFilter` of a Boolean field: the record handed to Page.Run reads `1` or `0` where its own GetFilter
//! reads `Yes`; a single value the TestPage set on a field without a filter reads `Yes` until a SetFilter replaces a filter;
//! after an action that follows a TestPage SetFilter, and after Close, the page reads as main reads (`pages/filter_reading.rs`,
//! assumptions testfilter-view-filter-number and testfilter-test-set-filter-reread).

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50140 "Bool Rec Entry"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Open; Boolean) { } field(3; Positive; Boolean) { } }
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
    actions { area(Processing) { action(SetOpen) { trigger OnAction() begin Rec.SetRange(Open, true); end; } } }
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
fn an_editable_list_keeps_mains_text() {
    take_hits();
    assert_eq!(text(run_in(SRC, "T", "EditableList")), "Yes");
    assert!(take_hits().is_empty());
}

#[test]
fn a_card_action_that_filters_away_its_row_is_refused() {
    let r = run_in(SRC, "T", "CardActionFiltersRowAway");
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Unsupported(m)) if m.contains("filtered away the row a Card shows")),
        "{r:?}"
    );
}
