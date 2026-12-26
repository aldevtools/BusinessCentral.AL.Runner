//! The test's write on the blank line of a part on an OpenView host without a source table (al-runner issue 11830,
//! `pages::sourceless_host_filter`): the walk corpus PR 2776 measures is served, every other one refused. The pages are
//! those of the neighbor app (tests/neighbors/11830-blank-line-insert).

use al_testrun::Outcome;

const ASSERT: &str = include_str!("../../../../tests/neighbors/11830-blank-line-insert/src/Assert.al");
const OBJECTS: &str = include_str!("../../../../tests/neighbors/11830-blank-line-insert/src/Objects.al");

const TESTS: &str = r#"
table 79885 "NB BI Init Row"
{
    fields
    {
        field(1; "Line No."; Integer) { InitValue = 20000; }
        field(2; "Component No."; Code[20]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 79886 "NB BI Init Part"
{
    PageType = ListPart;
    SourceTable = "NB BI Init Row";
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
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79887 "NB BI Init Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB BI Init Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
        }
    }
}

table 79888 "NB BI Twice Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Component No."; Code[20]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 79889 "NB BI Twice Part"
{
    PageType = ListPart;
    SourceTable = "NB BI Twice Row";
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
        Rec."Line No." := 1;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79878 "NB BI Twice Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB BI Twice Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
        }
    }
}

table 79874 "NB BI Unique Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Component No."; Code[20]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(U; "Component No.") { Unique = true; }
    }
}

page 79875 "NB BI Unique Part"
{
    PageType = ListPart;
    SourceTable = "NB BI Unique Row";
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
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79869 "NB BI Unique Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB BI Unique Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
        }
    }
}

codeunit 79865 "NB BI Two Filtered"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB BI Twice Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
    end;
}

codeunit 79866 "NB BI Unique Key"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB BI Unique Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
    end;
}

codeunit 79867 "NB BI Close Mid"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79895 "NB BI Two Tests"
{
    Subtype = Test;

    var
        Host: TestPage "NB SL Host";

    [Test]
    procedure A()
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
    end;

    [Test]
    procedure B()
    begin
        Host.Lines.First();
        Host.Lines.Next();
    end;
}

codeunit 79890 "NB BI Matching At End"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('SADDLE');
    end;
}

codeunit 79891 "NB BI Blank At End"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('');
    end;
}

codeunit 79892 "NB BI Long At End"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        asserterror Host.Lines.ComponentNo.SetValue('A VALUE LONGER THAN TWENTY');
    end;
}

codeunit 79893 "NB BI After Error"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        asserterror Host.Lines.ComponentNo.AssertEquals('NUT');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79894 "NB BI Init Value"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB BI Init Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}

page 79870 "NB BI Ranged Part"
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
        Rec.SetRange("Line No.", 1, 9);
        CurrPage.Update(false);
    end;
}

page 79871 "NB BI Ranged Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB BI Ranged Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
        }
    }
}

page 79872 "NB BI Zero Part"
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
        Rec."Line No." := 0;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79873 "NB BI Zero Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB BI Zero Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
        }
    }
}

codeunit 79880 "NB BI Matching Then Read"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('SADDLE');
        Host.Lines.ComponentNo.Value();
        Host.Close();
    end;
}

codeunit 79881 "NB BI Blank Value"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79882 "NB BI Close Early"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.ComponentNo.Value();
        Host.Close();
    end;
}

codeunit 79883 "NB BI Ranged"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB BI Ranged Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}

codeunit 79884 "NB BI Line Zero"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB BI Zero Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}

codeunit 79840 "NB BI Served"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'after set');
        Assert.IsTrue(Host.Lines.First(), 'first');
        Assert.AreEqual('SADDLE', Host.Lines.ComponentNo.Value(), 'first value');
        Assert.IsTrue(Host.Lines.Next(), 'written');
        Assert.AreEqual('BELL', Host.Lines.ComponentNo.Value(), 'written value');
        Assert.IsTrue(Host.Lines.Next(), 'blank');
        Assert.AreEqual('', Host.Lines.ComponentNo.Value(), 'blank value');
        Assert.IsFalse(Host.Lines.Next(), 'end');
        Host.Close();
    end;
}

codeunit 79841 "NB BI Matching Value"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Close();
    end;
}

codeunit 79842 "NB BI Next Without First"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.Next();
        Host.Close();
    end;
}

codeunit 79843 "NB BI First Twice"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.First();
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79844 "NB BI Previous"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Previous();
        Host.Close();
    end;
}

codeunit 79845 "NB BI Fourth Next"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Host.Lines.Next();
        Host.Lines.Next();
        Host.Close();
    end;
}

codeunit 79846 "NB BI Second Write"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.ComponentNo.SetValue('NUT');
        Host.Close();
    end;
}

codeunit 79847 "NB BI Filter After"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Close();
    end;
}

codeunit 79848 "NB BI Host Action After"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Build.Invoke();
        Host.Close();
    end;
}

codeunit 79849 "NB BI No Filter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}

codeunit 79850 "NB BI No First"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}

codeunit 79851 "NB BI Stored Part"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Stored Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}

"#;

fn outcome(codeunit: &str) -> Outcome {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}");
    let mut outcomes = al_testkit::outcomes_and_marks_in(&app, codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    outcomes.remove(0).1
}

/// The `tests` of `codeunit` pass, each with the assumption's mark.
fn assert_served(codeunit: &str, tests: usize) {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, codeunit);
    assert_eq!(outcomes.len(), tests, "{codeunit}: {outcomes:?}");
    for (_, outcome, marks) in &outcomes {
        assert!(
            matches!(outcome, Outcome::Pass)
                && marks.contains(&al_builtins::assumptions::Assumption::SourcelessHostPartFilter),
            "{codeunit}: {outcomes:?}"
        );
    }
}

fn assert_refused(codeunit: &str) {
    let outcome = outcome(codeunit);
    assert!(
        matches!(&outcome, Outcome::NotRun(why) if why.contains("on a part of a page without a source table")),
        "{codeunit}: {outcome:?}"
    );
}

/// NoSrcHostPartViewBlankLine.al:352.
#[test]
fn the_written_row_shows_below_the_filtered_one() {
    assert_served("NB BI Served", 1);
}

#[test]
fn a_written_value_the_filter_passes_is_refused() {
    assert_refused("NB BI Matching Value");
}

#[test]
fn a_next_without_first_after_the_write_is_refused() {
    assert_refused("NB BI Next Without First");
}

#[test]
fn a_second_first_after_the_write_is_refused() {
    assert_refused("NB BI First Twice");
}

#[test]
fn a_previous_after_the_write_is_refused() {
    assert_refused("NB BI Previous");
}

#[test]
fn a_next_past_the_measured_walk_is_refused() {
    assert_refused("NB BI Fourth Next");
}

#[test]
fn a_second_write_is_refused() {
    assert_refused("NB BI Second Write");
}

#[test]
fn a_filter_after_the_write_is_refused() {
    assert_refused("NB BI Filter After");
}

#[test]
fn a_host_action_after_the_write_is_refused() {
    assert_refused("NB BI Host Action After");
}

#[test]
fn a_write_on_the_unfiltered_line_is_refused() {
    assert_refused("NB BI No Filter");
}

#[test]
fn a_write_reached_without_first_is_refused() {
    assert_refused("NB BI No First");
}

#[test]
fn a_write_on_a_stored_part_is_refused() {
    assert_refused("NB BI Stored Part");
}

#[test]
fn a_read_of_a_written_value_the_filter_passes_is_refused() {
    assert_refused("NB BI Matching Then Read");
}

#[test]
fn a_blank_written_value_is_refused() {
    assert_refused("NB BI Blank Value");
}

#[test]
fn a_write_over_a_part_with_its_own_range_is_refused() {
    assert_refused("NB BI Ranged");
}

#[test]
fn a_write_over_a_part_with_a_row_at_line_zero_is_refused() {
    assert_refused("NB BI Line Zero");
}

/// NoSrcHostPartBlankLineWrite.al:243.
#[test]
fn a_close_right_after_the_write_is_served() {
    assert_served("NB BI Close Early", 1);
}

#[test]
fn a_walk_that_goes_on_in_another_test_is_flagged_there_too() {
    assert_served("NB BI Two Tests", 2);
}

#[test]
fn a_write_of_the_filters_value_is_refused_at_the_write() {
    assert_refused("NB BI Matching At End");
}

#[test]
fn a_blank_write_is_refused_at_the_write() {
    assert_refused("NB BI Blank At End");
}

#[test]
fn a_write_that_raises_is_refused() {
    assert_refused("NB BI Long At End");
}

#[test]
fn the_walk_after_a_failed_call_is_refused() {
    assert_refused("NB BI After Error");
}

#[test]
fn a_write_over_a_table_with_a_field_default_is_refused() {
    assert_refused("NB BI Init Value");
}

#[test]
fn a_write_with_two_rows_under_the_filter_is_refused() {
    assert_refused("NB BI Two Filtered");
}

#[test]
fn a_write_over_a_table_with_a_unique_key_is_refused() {
    assert_refused("NB BI Unique Key");
}

#[test]
fn a_close_in_the_middle_of_the_walk_is_refused() {
    assert_refused("NB BI Close Mid");
}
