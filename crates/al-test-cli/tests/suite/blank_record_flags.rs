//! The flag rule of the landing over an empty view (`blank-record-landing`, al-runner issue 6924; `pages/blank_record.rs`
//! `land_over_empty_view`): a test passes through the assumption only when BC's count of landings differs from main's AND a body
//! of the page, an extension or a subscriber would run. A quiet page keeps a clean pass; the shapes main ran nothing for are flagged.
//! Corpus PR 2392 TestBlankRowCardPlain, TestBlankRowListInsertNotAllowed, TestBlankRowCardPageEditableFalse.

use al_builtins::assumptions::Assumption::BlankRecordLanding as A;

const TABLE: &str = r#"
table 50160 "Br Flag Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { } }
}
"#;

fn marked(pages: &str, test_body: &str) -> bool {
    let src = format!(
        "{TABLE}{pages}
codeunit 50169 \"Br Flag Tests\"
{{
    Subtype = Test;

    [Test]
    procedure T()
    var P: TestPage \"Br Flag Page\";
    begin
        {test_body}
    end;
}}"
    );
    let o = al_testkit::outcomes_and_marks_alone_in(&src, "Br Flag Tests");
    let (_, outcome, marks) = o.first().expect("the test ran");
    assert!(matches!(outcome, al_testrun::Outcome::Pass), "{outcome:?}");
    marks.contains(&A)
}

fn page(kind: &str, props: &str, trigger: &str) -> String {
    let content = if kind == "Card" {
        "field(K; Rec.K) { }"
    } else {
        "repeater(R) { field(K; Rec.K) { } }"
    };
    format!(
        "page 50161 \"Br Flag Page\"
{{
    PageType = {kind};
    SourceTable = \"Br Flag Row\";
    {props}
    layout {{ area(Content) {{ {content} }} }}
    var Dummy: Integer;
    {trigger}
}}"
    )
}

const BODY: &str = "trigger OnNewRecord() begin Dummy := 1; end;";

#[test]
fn a_card_without_a_trigger_stays_a_clean_pass_at_the_open_and_at_first() {
    assert!(!marked(
        &page("Card", "", ""),
        "P.OpenEdit(); if P.First() then Error('a row');"
    ));
}

#[test]
fn a_card_with_a_body_runs_the_landing_main_ran_and_stays_clean() {
    assert!(!marked(&page("Card", "", BODY), "P.OpenEdit();"));
}

#[test]
fn a_list_that_denies_inserts_with_a_body_is_flagged() {
    assert!(marked(&page("List", "InsertAllowed = false;", BODY), "P.OpenEdit();"));
}

#[test]
fn a_list_that_denies_inserts_without_a_body_is_not_flagged() {
    assert!(!marked(&page("List", "InsertAllowed = false;", ""), "P.OpenEdit();"));
}

#[test]
fn a_card_that_is_not_editable_runs_no_landing_and_is_flagged_when_it_has_a_body() {
    assert!(marked(&page("Card", "Editable = false;", BODY), "P.OpenEdit();"));
}

#[test]
fn a_card_that_is_not_editable_without_a_body_is_not_flagged() {
    assert!(!marked(&page("Card", "Editable = false;", ""), "P.OpenEdit();"));
}
