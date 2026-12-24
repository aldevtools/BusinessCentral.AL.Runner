//! A TestPage filter on a part of a page without a source table (al-runner issue 11239, `pages::sourceless_host_filter`):
//! each of its two gates refuses, where the runner panicked before. The pages are those of the neighbor app
//! (tests/neighbors/11239-part-filter-panic). The corpus cells are testpage/parts/NoSrcHostPartFilter.al.

use al_testrun::Outcome;

const ASSERT: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Assert.al");
const OBJECTS: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Objects.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Tests.al");

/// The extra codeunits: one per refusal of the gates (`measured_reread`, `served`, and the limit after a served filter),
/// each making one call or starting from one state they refuse, and `NB SL Assert Equals`, which is served.
const FILTER_AT_OPEN: &str = r#"
codeunit 79792 "NB SL Previous After"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.Previous();
        Host.Close();
    end;
}

codeunit 79793 "NB SL No Look"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79794 "NB SL Empty Value"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Empty.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');

        Host.Close();
    end;
}

codeunit 79795 "NB SL Host Update"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.BuildAndUpdate.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');

        Host.Close();
    end;
}

codeunit 79796 "NB SL Saved Update"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.SaveBuild.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');

        Host.Close();
    end;
}

page 79797 "NB SL Extra Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;

    procedure SaveRefill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(true);
        CurrPage.Update(false);
    end;

    procedure Empty()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 79798 "NB SL Extra Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Extra Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
            action(SaveBuild) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.SaveRefill(); end; }
            action(Empty) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Empty(); end; }
            action(BuildAndUpdate) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); CurrPage.Update(false); end; }
        }
    }
}

codeunit 79791 "NB SL Filter After Write"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}
codeunit 79790 "NB SL Filter At Open"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Close();
    end;
}

codeunit 79780 "NB SL Action After"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Build.Invoke();
        Host.Close();
    end;
}

codeunit 79781 "NB SL First Twice"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79782 "NB SL Get Filter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.Filter.GetFilter("Component No.");
        Host.Close();
    end;
}

codeunit 79783 "NB SL Other Key"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Lines.Filter.SetCurrentKey("Line No.");
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79784 "NB SL Key Value Filter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Close();
    end;
}

codeunit 79785 "NB SL Two Actions"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79787 "NB SL Filter Key Field"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Line No.", '1');
        Host.Close();
    end;
}

page 79801 "NB SL Column Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79802 "NB SL Column Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Column Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
            action(BuildAndFail) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); Error('after the refill'); end; }
        }
    }
}

codeunit 79788 "NB SL Read Unmoved"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.ComponentNo.Value();
        Host.Close();
    end;
}

codeunit 79789 "NB SL Read Other Column"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Column Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.LineNo.Value();
        Host.Close();
    end;
}

codeunit 79799 "NB SL Ascending True"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Lines.Filter.Ascending(true);
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79800 "NB SL Failed Action"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Column Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        asserterror Host.BuildAndFail.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79786 "NB SL Clear Other Column"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Line No.", '');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79804 "NB SL First Filter Other Field"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Line No.", '2');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79805 "NB SL First Filter Cleared"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'S*');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79806 "NB SL Ascending Read"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Message(Format(Host.Lines.Filter.Ascending()));
        Host.Close();
    end;
}

codeunit 79807 "NB SL Reopened"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Close();
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79803 "NB SL Assert Equals"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.ComponentNo.AssertEquals('WHEEL');
        Host.Close();
    end;
}
"#;

/// The codeunits refused after a served filter.
const AFTER_SERVED: [&str; 10] = [
    "NB SL Ascending Read",
    "NB SL Read Unmoved",
    "NB SL Read Other Column",
    "NB SL Ascending True",
    "NB SL Previous After",
    "NB SL Action After",
    "NB SL First Twice",
    "NB SL Get Filter",
    "NB SL Other Key",
    "NB SL Key Value Filter",
];

fn assert_refused(codeunit: &str) {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = &outcomes[0];
    assert!(
        matches!(outcome, Outcome::NotRun(why) if why.contains("on a part of a page without a source table")),
        "{codeunit}: {outcome:?}"
    );
    // A refusal after a served filter leaves that filter's mark.
    assert!(
        marks.is_empty() || AFTER_SERVED.contains(&codeunit),
        "{codeunit}: {marks:?}"
    );
}

#[test]
fn a_filter_at_open_is_refused() {
    assert_refused("NB SL Filter At Open");
}

#[test]
fn a_filter_after_a_test_write_on_the_part_is_refused() {
    assert_refused("NB SL Filter After Write");
}

#[test]
fn a_move_the_probe_did_not_make_after_a_served_filter_is_refused() {
    assert_refused("NB SL Previous After");
}

#[test]
fn a_filter_without_a_look_at_the_earlier_one_is_refused() {
    assert_refused("NB SL No Look");
}

#[test]
fn a_value_filter_over_an_emptied_part_is_refused() {
    assert_refused("NB SL Empty Value");
}

#[test]
fn a_filter_after_the_hosts_own_update_is_refused() {
    assert_refused("NB SL Host Update");
}

#[test]
fn a_filter_after_a_saving_update_of_the_part_is_refused() {
    assert_refused("NB SL Saved Update");
}

#[test]
fn a_host_action_after_a_served_filter_is_refused() {
    assert_refused("NB SL Action After");
}

#[test]
fn a_second_first_after_a_served_filter_is_refused() {
    assert_refused("NB SL First Twice");
}

#[test]
fn a_filter_read_the_probe_did_not_make_is_refused() {
    assert_refused("NB SL Get Filter");
}

#[test]
fn a_key_the_probe_did_not_set_is_refused() {
    assert_refused("NB SL Other Key");
}

#[test]
fn a_key_over_a_value_filter_is_refused() {
    assert_refused("NB SL Key Value Filter");
}

#[test]
fn a_second_action_more_than_the_probe_made_is_refused() {
    assert_refused("NB SL Two Actions");
}

#[test]
fn a_filter_on_a_primary_key_field_is_refused() {
    assert_refused("NB SL Filter Key Field");
}

#[test]
fn a_value_read_before_a_move_is_refused() {
    assert_refused("NB SL Read Unmoved");
}

#[test]
fn a_read_of_a_column_no_probe_read_is_refused() {
    assert_refused("NB SL Read Other Column");
}

#[test]
fn an_order_the_probe_did_not_set_is_refused() {
    assert_refused("NB SL Ascending True");
}

#[test]
fn a_filter_after_a_failed_action_is_refused() {
    assert_refused("NB SL Failed Action");
}

#[test]
fn a_clear_of_a_column_the_test_did_not_filter_is_refused() {
    assert_refused("NB SL Clear Other Column");
}

#[test]
fn a_first_filter_on_another_field_is_refused() {
    assert_refused("NB SL First Filter Other Field");
}

#[test]
fn a_first_filter_that_is_no_one_value_is_refused() {
    assert_refused("NB SL First Filter Cleared");
}

#[test]
fn an_order_read_after_a_served_filter_is_refused() {
    assert_refused("NB SL Ascending Read");
}

/// The progress starts over with the page (`PageState::forget_pinned_scenario`).
#[test]
fn a_filter_after_the_host_reopened_is_served_again() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Reopened");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Pass, marks)] if !marks.is_empty()),
        "{outcomes:?}"
    );
}

/// `AssertEquals` reads the value as `Value()` does (the maintainer's round 2 review of PR 11449).
#[test]
fn an_assert_equals_after_a_served_filter_is_served() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Assert Equals");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Pass, marks)] if !marks.is_empty()),
        "{outcomes:?}"
    );
}
