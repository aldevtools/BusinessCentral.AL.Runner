//! What a page an action opened with `RunPageMode = Create` refuses once its new row fell outside its filters, beyond
//! the measured cells (al-vm `pages/runobject/create_onto_view.rs`).

use al_test_cli::report::Outcome;

const OBJECTS: &str = r#"
table 61200 "COV Host" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 61201 "COV Doc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[10]) { }
        field(3; "Sell-to No."; Code[10]) { }
        field(4; Memo; Code[10]) { }
    }
    keys { key(PK; "Doc Type", "No.") { } }
}
page 61200 "COV Host Card"
{
    PageType = Card;
    SourceTable = "COV Host";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions { area(Processing) { action(NewDoc) { RunObject = page "COV Card"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; } } }
}
page 61201 "COV Card"
{
    PageType = Card;
    SourceTable = "COV Doc";
    SourceTableView = where("Doc Type" = filter(Order));
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Sell; Rec."Sell-to No.") { }
            field(Quiet; Rec.Memo) { trigger OnValidate() begin end; }
            field(Other; Rec.Memo) { trigger OnValidate() begin Rec."Sell-to No." := 'X'; end; }
            field(Own; Rec.Memo) { trigger OnValidate() begin Rec.Memo := 'X'; end; }
            field(Raises; Rec.Memo) { trigger OnValidate() begin Error('own'); end; }
        }
    }
}
"#;

/// The outcome of `step`, called as a TryFunction, and then `after`. The TestPages are globals of the test codeunit: the end of
/// the scope of a local one would refuse first and hide the reason.
fn outcome(step: &str, after: &str) -> Outcome {
    let src = format!(
        "{OBJECTS}
codeunit 61200 T
{{
    Subtype = Test;
    var H: TestPage \"COV Host Card\"; C: TestPage \"COV Card\";
    [TryFunction] local procedure Step() begin {step} end;
    [Test] procedure P()
    var R: Record \"COV Host\";
    begin
        R.\"No.\" := 'H1';
        R.Insert();
        H.OpenEdit();
        C.Trap();
        H.NewDoc.Invoke();
        if Step() then Error('nothing raised');
        {after}
    end;
}}"
    );
    al_testkit::outcomes_in(&src, "T").pop().expect("one test").1
}

fn refusal(step: &str, after: &str) -> String {
    match outcome(step, after) {
        Outcome::NotRun(why) => why,
        other => panic!("{step}: {other:?}"),
    }
}

#[test]
fn an_on_validate_that_does_more_than_the_measured_one_is_refused_after_the_insert_outside_the_view() {
    for control in ["Other", "Own", "Raises"] {
        let why = refusal(&format!("C.{control}.SetValue('M1');"), "C.Close();");
        assert!(
            why.contains("an OnValidate that raised, wrote or changed a field or a filter"),
            "{control}: {why}"
        );
    }
    let quiet = outcome("C.Quiet.SetValue('M1');", "C.Close();");
    assert!(matches!(quiet, Outcome::Pass), "{quiet:?}");
}

#[test]
fn a_read_after_activate_inserted_outside_the_view_is_refused() {
    let why = refusal("C.Sell.Activate();", "C.Sell.AssertEquals('');");
    assert!(
        why.contains("after Activate() inserted a new row outside its filters"),
        "{why}"
    );
}
