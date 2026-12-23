//! A part without a source table whose procedure, called from its host, runs `CurrPage.Update` (al-runner issues 10340 and
//! 10372, `pages::part_kept_view` → `pages::no_source_part_pins`). The measured shapes are served under assumption
//! `sourceless-part-own-update`; every other shape is refused, and the tests after a refused one still run. The pages are
//! those of the neighbor app (fixtures/10340-sourceless-part-kept-view): the reporter's repro under other names.
//! The corpus cells themselves are testpage/parts/NoSrcPartOwnUpdate.al.

use al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/Pages.al");
const TESTS: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/Tests.al");

/// The codeunit of the neighbor app that runs the reporter's test.
const REPORTER: &str = "NSP Action Update";

/// The one test of `codeunit` in `pages` with the neighbor tests and `extra`, with its outcome and marks.
fn only_test_in(pages: &str, extra: &str, codeunit: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{pages}{TESTS}{extra}"), codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

/// `outcome` is a refusal by the gate of al-runner issue 10372, and `marks` lack the assumption; `what` names the case.
fn assert_refused_by_the_gate(what: &str, outcome: &Outcome, marks: &[al_builtins::assumptions::Assumption]) {
    assert!(
        matches!(outcome, Outcome::NotRun(why) if why.contains("in a shape no cell of") && why.contains("10372")),
        "{what}: {outcome:?}"
    );
    assert!(!marks.contains(&A), "{what}: {marks:?}");
}

/// The test of `codeunit` passes under the assumption.
fn assert_served(pages: &str, extra: &str, codeunit: &str) {
    let (outcome, marks) = only_test_in(pages, extra, codeunit);
    assert!(matches!(outcome, Outcome::Pass), "{codeunit}: {outcome:?}");
    assert_eq!(marks, vec![A], "{codeunit}");
}

fn assert_refused_in(pages: &str, extra: &str, codeunit: &str) {
    let (outcome, marks) = only_test_in(pages, extra, codeunit);
    assert_refused_by_the_gate(codeunit, &outcome, &marks);
}

/// The neighbor pages with `from` replaced by `to` once.
fn changed(from: &str, to: &str) -> String {
    assert!(PAGES.contains(from), "{from}");
    PAGES.replacen(from, to, 1)
}

#[test]
fn the_reporters_repro_shows_the_text_under_the_assumption() {
    assert_served(PAGES, "", REPORTER);
}

/// Other routes and pages the corpus cells measure: OpenEdit, a trapped Page.Run, and a Card host with
/// OnAfterGetCurrRecord and a second part.
#[test]
fn other_measured_routes_and_hosts_are_served() {
    for codeunit in ["NSP OpenEdit Action", "NSP Trapped Run Action", "NSP Card Host Action"] {
        assert_served(PAGES, "", codeunit);
    }
}

/// The rule reads neither the part's procedure body, its other controls, nor the host's: BC's answer is the same on every
/// measured body.
#[test]
fn a_changed_body_is_served() {
    for (from, to) in [
        (
            "        MessageText := NewMessage;\n",
            "        MessageText := NewMessage;\n        MessageText := MessageText;\n",
        ),
        (
            "        MessageText := NewMessage;\n        CurrPage.Update(false);",
            "        MessageText := NewMessage;\n        CurrPage.Update(true);",
        ),
        (
            "                field(Message; Rec.Message) { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
            "                field(Message; Rec.Message) { ApplicationArea = All; }\n                field(Other; Rec.\"No.\") { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
        ),
    ] {
        assert_served(&changed(from, to), "", REPORTER);
    }
}

/// A part of PageType Card (BC's TestPage does not find its field), a StandardDialog host (BC's TestPage does not find its
/// actions), and hosts that serve their own rows (BC reruns those triggers after the action).
#[test]
fn unserved_page_types_and_host_find_triggers_are_refused() {
    for (from, to) in [
        (
            "page 79901 \"NSP Message Part\"\n{\n    PageType = CardPart;",
            "page 79901 \"NSP Message Part\"\n{\n    PageType = Card;",
        ),
        (
            "    PageType = List;\n    SourceTable = \"NSP Row\";",
            "    PageType = StandardDialog;\n    SourceTable = \"NSP Row\";",
        ),
        (
            "}\n\npage 79903",
            "\n    trigger OnFindRecord(Which: Text): Boolean\n    begin\n        exit(Rec.Find(Which));\n    end;\n}\n\npage 79903",
        ),
        (
            "}\n\npage 79903",
            "\n    trigger OnNextRecord(Steps: Integer): Integer\n    begin\n        exit(Rec.Next(Steps));\n    end;\n}\n\npage 79903",
        ),
    ] {
        assert_refused_in(&changed(from, to), "", REPORTER);
    }
}

/// A part with its own row trigger or event subscriber is served only on the pages of its measured cell.
#[test]
fn a_triggered_part_on_other_pages_is_refused() {
    const SUBSCRIBER: &str = r#"
codeunit 79920 "NSP Part Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NSP Message Part", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnPartAfterGetCurrRecord()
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
    assert_refused_in(PAGES, SUBSCRIBER, REPORTER);
    assert_refused_in(PAGES, PART_EXTENSION, REPORTER);
}

/// A test codeunit `name` (id `id`) with one test whose body runs `steps` on the reporter's host, `handlers` after it.
fn reporter_route(id: u32, name: &str, vars: &str, steps: &str, handler_attr: &str, handlers: &str) -> String {
    format!(
        r#"
codeunit {id} "{name}"
{{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    {handler_attr}
    procedure Route()
    var
        Check: Codeunit "NSP Check";
        {vars}
    begin
        Check.SeedRows();
        {steps}
    end;
{handlers}
}}
"#
    )
}

/// The ModalPageHandler of the reporter's host: its one action on the first row.
const REPORTER_MODAL_HANDLER: &str = r#"
    [ModalPageHandler]
    procedure RowListHandler(var RowList: TestPage "NSP Row List")
    begin
        RowList.First();
        RowList.ShowMessage.Invoke();
    end;"#;

/// A Page variable's RunModal, with or without LookupMode(true), and a static RunModal whose return value is used (which
/// opens the page as a lookup) are routes no cell measures; the static statement form is measured.
#[test]
fn only_the_static_run_modal_statement_is_served_of_the_modal_routes() {
    let route = |steps: &str, vars: &str| {
        reporter_route(
            79923,
            "NSP Modal Route",
            vars,
            steps,
            "[HandlerFunctions('RowListHandler')]",
            REPORTER_MODAL_HANDLER,
        )
    };
    let statement = route("Page.RunModal(Page::\"NSP Row List\");", "");
    assert_served(PAGES, &statement, "NSP Modal Route");
    for (steps, vars) in [
        ("RowListPage.RunModal();", "RowListPage: Page \"NSP Row List\";"),
        (
            "RowListPage.LookupMode(true);\n        RowListPage.RunModal();",
            "RowListPage: Page \"NSP Row List\";",
        ),
        ("if Page.RunModal(Page::\"NSP Row List\") = Action::LookupOK then;", ""),
    ] {
        assert_refused_in(PAGES, &route(steps, vars), "NSP Modal Route");
    }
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
        !matches!(&outcome, Outcome::NotRun(why) if why.contains("10372") || why.contains("panic")),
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
        RowListPage: Page "NSP Row List";
    begin
        Check.SeedRows();
        RowListPage.RunModal();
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
    let source = LATER.replace(
        "    [Test]\n    procedure A_Refused()",
        "    [Test]\n    [HandlerFunctions('RowListHandler')]\n    procedure A_Refused()",
    );
    let source = source.replace(
        "\n    [Test]\n    procedure B_Later()",
        &format!("{REPORTER_MODAL_HANDLER}\n\n    [Test]\n    procedure B_Later()"),
    );
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}{source}"), "NSP Refused Then Later");
    let names: Vec<&str> = outcomes.iter().map(|(n, _, _)| n.as_str()).collect();
    assert_eq!(names, ["A_Refused", "B_Later"]);
    assert_refused_by_the_gate("A_Refused", &outcomes[0].1, &outcomes[0].2);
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

/// A part a page extension adds, hidden at the open and shown by the host's row trigger that fills it (the shape of the
/// NST_ExtDoc cells).
#[test]
fn a_part_shown_after_the_open_by_the_hosts_row_trigger_is_served() {
    const SHOWN_LATER: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/ShownLater.al");
    assert_served(PAGES, SHOWN_LATER, "NSP Shown Later");
}
