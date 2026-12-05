//! A part without a source table whose procedure, called from its host, runs `CurrPage.Update` (al-runner issue 10340,
//! `pages::part_kept_view` → `pages::no_source_part_pins`). The runner panicked reading the part's Rec, and the panic stopped
//! every later test in its codeunit. The neighbor app (tests/neighbors/10340-sourceless-part-kept-view) holds the reporter's
//! repro under other names: it runs under assumption `sourceless-part-own-update`, line for line. One change to its pages,
//! or a route the reporter did not measure, is refused, and the tests after a refused one still run.

use al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Pages.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Tests.al");

/// The codeunit of the neighbor app that runs the reporter's test.
const REPORTER: &str = "NSP Action Update";

/// The one test of `codeunit` in `pages` with the neighbor tests and `extra`, with its outcome and marks.
fn only_test_in(pages: &str, extra: &str, codeunit: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{pages}{TESTS}{extra}"), codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

/// The one test of `codeunit` in `pages` with the neighbor tests and `extra` is refused by the gate of al-runner issue
/// 10340, and it is not marked with the assumption.
fn assert_refused_in(pages: &str, extra: &str, codeunit: &str) {
    let (outcome, marks) = only_test_in(pages, extra, codeunit);
    assert!(
        matches!(&outcome, Outcome::NotRun(why) if why.contains("al-runner issue 10340")),
        "{codeunit}: {outcome:?}"
    );
    assert!(!marks.contains(&A), "{codeunit}: {marks:?}");
}

/// The neighbor pages with `from` replaced by `to` once.
fn changed(from: &str, to: &str) -> String {
    assert!(PAGES.contains(from), "{from}");
    PAGES.replacen(from, to, 1)
}

/// The reporter's test on the neighbor pages with `from` replaced by `to` is refused.
fn assert_change_refused(from: &str, to: &str) {
    assert_refused_in(&changed(from, to), "", REPORTER);
}

/// The reporter's repro, under other names: the part shows the row's text, as the reporter saw on BC.
#[test]
fn the_reporters_repro_shows_the_text_under_the_assumption() {
    let (outcome, marks) = only_test_in(PAGES, "", REPORTER);
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks, vec![A]);
}

/// The reporter's part with one more statement in the procedure that runs the Update.
#[test]
fn a_statement_more_in_the_parts_procedure_is_refused() {
    assert_change_refused(
        "        MessageText := NewMessage;\n",
        "        MessageText := NewMessage;\n        MessageText := MessageText;\n",
    );
}

/// The reporter's part asking for Update(true).
#[test]
fn the_parts_update_true_is_refused() {
    assert_change_refused(
        "        MessageText := NewMessage;\n        CurrPage.Update(false);",
        "        MessageText := NewMessage;\n        CurrPage.Update(true);",
    );
}

/// The reporter's part of PageType Card: no cell measures one.
#[test]
fn a_card_type_part_is_refused() {
    assert_change_refused(
        "page 79901 \"NSP Message Part\"\n{\n    PageType = CardPart;",
        "page 79901 \"NSP Message Part\"\n{\n    PageType = Card;",
    );
}

/// The reporter's part with a part of its own.
#[test]
fn a_part_with_parts_is_refused() {
    assert_change_refused(
        "                Caption = 'Message Text';\n            }\n",
        "                Caption = 'Message Text';\n            }\n            part(Child; \"NSP Quiet Part\") { ApplicationArea = All; }\n",
    );
}

/// The reporter's host with one more control.
#[test]
fn a_control_more_on_the_host_is_refused() {
    assert_change_refused(
        "                field(Message; Rec.Message) { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
        "                field(Message; Rec.Message) { ApplicationArea = All; }\n                field(Other; Rec.\"No.\") { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
    );
}

/// The reporter's host of a page type no cell over the reporter's table measures.
#[test]
fn a_host_of_an_unmeasured_page_type_is_refused() {
    assert_change_refused(
        "    PageType = List;\n    SourceTable = \"NSP Row\";",
        "    PageType = ListPlus;\n    SourceTable = \"NSP Row\";",
    );
}

/// The reporter's host serving its rows from its own OnFindRecord.
#[test]
fn a_host_with_on_find_record_is_refused() {
    assert_change_refused(
        "}\n\npage 79903",
        "\n    trigger OnFindRecord(Which: Text): Boolean\n    begin\n        exit(Rec.Find(Which));\n    end;\n}\n\npage 79903",
    );
}

/// The reporter's host serving its rows from its own OnNextRecord.
#[test]
fn a_host_with_on_next_record_is_refused() {
    assert_change_refused(
        "}\n\npage 79903",
        "\n    trigger OnNextRecord(Steps: Integer): Integer\n    begin\n        exit(Rec.Next(Steps));\n    end;\n}\n\npage 79903",
    );
}

/// The reporter's table with one more field.
#[test]
fn a_field_more_in_the_table_is_refused() {
    assert_change_refused(
        "        field(2; Message; Text[100]) { }\n",
        "        field(2; Message; Text[100]) { }\n        field(3; Extra; Integer) { }\n",
    );
}

/// A subscriber to the OnAfterGetCurrRecordEvent of the reporter's part.
#[test]
fn a_subscriber_to_the_parts_event_is_refused() {
    const SUBSCRIBER: &str = r#"
codeunit 79920 "NSP Part Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NSP Message Part", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnPartAfterGetCurrRecord()
    begin
    end;
}
"#;
    assert_refused_in(PAGES, SUBSCRIBER, REPORTER);
}

/// A page extension that adds an OnAfterGetCurrRecord to the reporter's host, and one that adds it to the part: the probe's
/// page-extension cells (cells 19 and 27) are not compared line for line, so both are refused.
#[test]
fn a_page_extension_on_the_host_or_the_part_is_refused() {
    const HOST_EXTENSION: &str = r#"
pageextension 79921 "NSP Row List Ext" extends "NSP Row List"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
"#;
    const PART_EXTENSION: &str = r#"
pageextension 79922 "NSP Message Part Ext" extends "NSP Message Part"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
"#;
    assert_refused_in(PAGES, HOST_EXTENSION, REPORTER);
    assert_refused_in(PAGES, PART_EXTENSION, REPORTER);
}

/// The reporter's pages on routes the reporter did not measure: OpenEdit, and Page.Run trapped by the test.
#[test]
fn a_route_the_reporter_did_not_measure_is_refused() {
    assert_refused_in(PAGES, "", "NSP OpenEdit Refused");
    assert_refused_in(PAGES, "", "NSP Trapped Run Refused");
}

/// The reporter's host in lookup mode, run modally by a Page variable and answered by a ModalPageHandler.
#[test]
fn a_host_in_lookup_mode_is_refused() {
    const LOOKUP: &str = r#"
codeunit 79921 "NSP Lookup Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('RowListHandler')]
    procedure LookupListHost_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowListPage: Page "NSP Row List";
    begin
        Check.SeedRows();
        RowListPage.LookupMode(true);
        RowListPage.RunModal();
    end;

    [ModalPageHandler]
    procedure RowListHandler(var RowList: TestPage "NSP Row List")
    begin
        RowList.First();
        RowList.ShowMessage.Invoke();
    end;
}
"#;
    assert_refused_in(PAGES, LOOKUP, "NSP Lookup Refused");
}

/// The reporter's part on a Card host with OnAfterGetCurrRecord and a part over a table: pages no cell measures.
#[test]
fn pages_no_cell_measures_are_refused() {
    assert_refused_in(PAGES, "", "NSP Card Host Refused");
}

/// The reporter's part inside a part of the host asks to keep no view (`keep_part_view` stops at a part of a part), so it
/// never reaches the gate: it is neither refused by it nor marked with the assumption.
#[test]
fn a_part_of_a_part_stays_off_the_gate() {
    const OUTER: &str = r#"
page 79922 "NSP Outer Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            part(Inner; "NSP Message Part") { ApplicationArea = All; }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        CurrPage.Inner.Page.SetMessage(NewMessage);
    end;
}
"#;
    let pages = changed(
        "            part(MessagePart; \"NSP Message Part\")\n            {",
        "            part(MessagePart; \"NSP Outer Part\")\n            {",
    );
    let (outcome, marks) = only_test_in(&pages, OUTER, REPORTER);
    assert!(
        !matches!(&outcome, Outcome::NotRun(why) if why.contains("10340") || why.contains("panic")),
        "{outcome:?}"
    );
    assert!(!marks.contains(&A), "{marks:?}");
}

/// A refused Update stops only its own test: the next test of the codeunit runs, served.
#[test]
fn a_refused_update_leaves_the_later_tests_of_its_codeunit_to_run() {
    const LATER: &str = r#"
codeunit 79916 "NSP Refused Then Later"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_Refused()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenEdit();
        RowList.First();
        RowList.ShowMessage.Invoke();
    end;

    [Test]
    procedure B_Later()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenView();
        RowList.First();
        RowList.ShowMessage.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
    end;
}
"#;
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}{LATER}"), "NSP Refused Then Later");
    let names: Vec<&str> = outcomes.iter().map(|(n, _, _)| n.as_str()).collect();
    assert_eq!(names, ["A_Refused", "B_Later"]);
    assert!(
        matches!(&outcomes[0].1, Outcome::NotRun(why) if why.contains("al-runner issue 10340")),
        "{:?}",
        outcomes[0].1
    );
    assert!(matches!(outcomes[1].1, Outcome::Pass), "{:?}", outcomes[1].1);
    assert!(outcomes[1].2.contains(&A), "{:?}", outcomes[1].2);
}

/// The controls never reach the gate: a part over no table whose procedure runs no Update, and a part over a table that
/// keeps its view.
#[test]
fn the_controls_pass_unmarked() {
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), "NSP Controls");
    assert_eq!(outcomes.len(), 2, "{outcomes:?}");
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(!marks.contains(&A), "{name}: {marks:?}");
    }
}
